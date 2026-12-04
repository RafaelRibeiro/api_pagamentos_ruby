
# Define os serviços responsáveis pelas operações de pagamento.
module Payments
  # Representa uma rejeição HTTP retornada pelo gateway.
  class GatewayError < StandardError
    attr_reader :payment # Permite recuperar o pagamento que apresentou falha.

    # Inicializa o erro mantendo uma referência ao pagamento persistido.
    def initialize(payment)
      @payment = payment
      super("O gateway rejeitou a solicitação de pagamento.")
    end
  end

  # Responsável por coordenar a criação de um pagamento.
  class CreatePayment
    attr_reader :payment, :created # Permite consultar o pagamento e identificar se ele foi criado nesta execução.

    # Inicializa o serviço com os dados recebidos para criar o pagamento.
    def initialize(
      amount:,                    # Valor financeiro do pagamento.
      currency: "BRL",            # Moeda utilizada, com BRL como padrão.
      payment_method: "pix",      # Método de pagamento, com PIX como padrão.
      description: nil,           # Descrição opcional do pagamento.
      customer_email: nil,        # E-mail opcional do cliente.
      external_reference: nil,    # Referência externa para identificar o pedido.
      idempotency_key: nil        # Chave utilizada para evitar pagamentos duplicados.
    )
      @amount = BigDecimal(amount.to_s)          # Converte o valor para decimal, evitando imprecisão em operações financeiras.
      @currency = currency                      # Armazena a moeda recebida.
      @payment_method = payment_method          # Armazena o método de pagamento.
      @description = description                # Armazena a descrição do pagamento.
      @customer_email = customer_email          # Armazena o e-mail do cliente.
      @external_reference = external_reference  # Armazena a referência externa do pedido.
      @idempotency_key = idempotency_key.presence # Converte valores vazios para nil.
      @created = false                          # Indica inicialmente que nenhum pagamento novo foi criado.
    end

    # Executa o fluxo completo de criação de um pagamento.
    def call
      # Reutiliza o pagamento quando a chave de idempotência já foi utilizada.
      existing_payment = Payment.find_by(idempotency_key: @idempotency_key) if @idempotency_key.present?

      if existing_payment
        @payment = existing_payment # Recupera o pagamento já registrado.
        return @payment             # Encerra o fluxo sem criar outro pagamento.
      end

      # Converte o valor para centavos, evitando imprecisão decimal.
      amount_cents = (@amount * 100).round(0).to_i

      # Cria o objeto em memória para validar os dados antes de acessar o gateway.
      @payment = Payment.new(
        amount_cents: amount_cents,                 # Valor do pagamento armazenado em centavos.
        currency: @currency,                        # Moeda utilizada na transação.
        provider: "JUNTOS_SE_FAZ",                   # Gateway responsável pelo processamento.
        payment_method: @payment_method,            # Método de pagamento utilizado, como PIX.
        status: "pending",                          # Define o pagamento como pendente inicialmente.
        description: @description,                 # Descrição opcional do pagamento.
        customer_email: @customer_email,           # E-mail do cliente, quando informado.
        external_reference: @external_reference,   # Referência externa para identificar o pedido.
        idempotency_key: @idempotency_key          # Chave que impede a criação de pagamentos duplicados.
      )

      # Executa as validações do model sem persistir o pagamento no banco.
      @payment.validate!

      # Impede a integração quando o token não estiver configurado.
      raise "Token do gateway Juntos Se Faz não configurado." if api_token.blank?

      # Persiste o pagamento somente depois das validações e da verificação do token.
      @payment.save!

      @created = true # Indica que um novo pagamento foi persistido no banco de dados.

      # Registra o primeiro status no histórico.
      @payment.payment_status_histories.create!(
        from_status: nil,                         # Não existe status anterior na criação do pagamento.
        to_status: "pending",                     # Primeiro status registrado para o pagamento.
        reason: "Pagamento criado na aplicação." # Motivo da criação do registro no histórico.
      )

      # Monta os dados enviados ao gateway.
      payload = {
        amount: @amount.to_f,           # Valor do pagamento convertido para número decimal.
        currency: @currency,            # Moeda utilizada na transação.
        description: @description,      # Descrição do pagamento.
        email: @customer_email,         # E-mail do cliente.
        reference: @external_reference, # Referência externa do pedido.
        method: @payment_method         # Método de pagamento solicitado.
      }.compact # Remove os campos sem valor antes de enviar a requisição.

      # Envia a solicitação ao gateway.
      response = JuntosSeFaz::Client.new.create_payment(payload)

      # Interpreta a resposta JSON do gateway.
      response_body = JSON.parse(response.body)

      # Guarda a resposta original para auditoria.
      @payment.update!(provider_response: response_body)

      # Processa uma resposta HTTP bem-sucedida.
      if response.success?
        update_payment_from_response(@payment, response_body) # Atualiza os dados com a resposta do gateway.
      else
        # Marca o pagamento como falha quando o gateway rejeita a solicitação.
        update_payment_status(
          @payment,
          "failed",                                         # Novo status do pagamento.
          "Gateway respondeu com HTTP #{response.status}." # Motivo da alteração de status.
        )

        # Interrompe o fluxo e informa à camada HTTP que o gateway rejeitou a solicitação.
        raise GatewayError.new(@payment)
      end

      @payment # Retorna o pagamento criado ou atualizado.
    rescue Faraday::Error => error
      # Registra falhas de comunicação com o gateway.
      if @payment&.persisted?
        update_payment_status(
          @payment,
          "failed",                            # Marca o pagamento como falha.
          "Erro de comunicação com o gateway." # Explica o motivo da falha.
        )
      end

      raise error # Propaga o erro para a camada que chamou o serviço.
    rescue JSON::ParserError
      # Registra que o gateway devolveu uma resposta inválida.
      if @payment&.persisted?
        update_payment_status(
          @payment,
          "failed",                                         # Marca o pagamento como falha.
          "O gateway retornou uma resposta JSON inválida." # Explica o motivo da falha.
        )
      end

      raise # Propaga o erro para a camada responsável pelo tratamento.
    end

    private

    # Recupera o token configurado no ambiente.
    def api_token
      ENV["JUNTOS_SE_FAZ_API_TOKEN"] # Lê a credencial sem expor seu conteúdo no código.
    end

    # Atualiza o pagamento com os dados retornados pelo gateway.
    def update_payment_from_response(payment, response_body)
      returned_status = response_body["status"].to_s # Obtém o status informado pelo gateway.

      # Aceita somente status conhecidos pela aplicação.
      new_status = Payment::STATUSES.include?(returned_status) ? returned_status : "pending"

      # Armazena o identificador retornado pelo gateway e a resposta original.
      payment.update!(
        provider_payment_id: response_body["id"], # Identificador do pagamento no gateway.
        provider_response: response_body          # Resposta completa recebida do gateway.
      )

      # Atualiza o status e registra a transição no histórico.
      update_payment_status(
        payment,
        new_status,                      # Novo status retornado pelo gateway.
        "Status retornado pelo gateway." # Motivo da alteração.
      )
    end

    # Atualiza o status e registra a alteração no histórico.
    def update_payment_status(payment, new_status, reason)
      previous_status = payment.status # Guarda o status anterior antes da alteração.

      return if previous_status == new_status # Evita registrar uma transição sem mudança de status.

      payment.update!(status: new_status) # Atualiza o status atual do pagamento.

      # Registra a transição no histórico.
      payment.payment_status_histories.create!(
        from_status: previous_status, # Status anterior à alteração.
        to_status: new_status,         # Novo status do pagamento.
        reason: reason                 # Motivo da alteração.
      )
    end
  end
end
