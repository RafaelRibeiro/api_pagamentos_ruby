
# Controla as operações HTTP relacionadas aos pagamentos da API.
module Api
  module V1
    class PaymentsController < ApplicationController
      # Cria um novo pagamento ou recupera um pagamento existente por idempotência.
      def create
        # Obtém somente os dados permitidos da requisição.
        attributes = payment_params

        # Inicializa o serviço responsável pela criação do pagamento.
        service = Payments::CreatePayment.new(
          amount: attributes[:amount],                                    # Valor financeiro enviado pelo cliente.
          currency: attributes[:currency].presence || "BRL",              # Define BRL como padrão caso a moeda não seja informada.
          payment_method: attributes[:payment_method].presence || "pix",  # Define PIX como método padrão caso não seja informado.
          description: attributes[:description],                          # Descrição opcional do pagamento.
          customer_email: attributes[:customer_email],                    # E-mail opcional do cliente.
          external_reference: attributes[:external_reference],            # Referência externa para relacionar o pagamento a um pedido.
          idempotency_key: request.headers["Idempotency-Key"]             # Chave utilizada para evitar pagamentos duplicados.
        )

        # Executa o serviço e obtém o pagamento criado ou reutilizado.
        payment = service.call

        # Define o status HTTP conforme o resultado da operação.
        response_status = service.created ? :created : :ok

        # Retorna os dados do pagamento com o status HTTP adequado.
        render json: serialize_payment(payment), status: response_status
      rescue Payments::GatewayError => error
        # Informa que o gateway rejeitou a solicitação, preservando o pagamento registrado.
        render json: {
          error: "O gateway rejeitou a solicitação de pagamento.",
          payment_id: error.payment.id,
          status: error.payment.status
        }, status: :bad_gateway
      rescue ActiveRecord::RecordInvalid => error
        # Retorna os erros de validação do modelo.
        render json: {
          error: "Não foi possível criar o pagamento.",
          details: error.record.errors.full_messages
        }, status: :unprocessable_entity
      rescue ActionController::ParameterMissing => error
        # Informa quando o objeto payment não foi enviado.
        render json: {
          error: "Parâmetros obrigatórios ausentes.",
          details: error.message
        }, status: :bad_request
      rescue RuntimeError => error
        # Informa quando a integração não possui credenciais.
        if error.message.include?("Token do gateway")
          render json: {
            error: "Integração com o gateway indisponível."
          }, status: :service_unavailable
        else
          raise error
        end
      rescue Faraday::Error, JSON::ParserError
        # Informa quando o gateway não responde corretamente.
        render json: {
          error: "Não foi possível concluir a comunicação com o gateway."
        }, status: :bad_gateway
      rescue ArgumentError
        # Trata valores numéricos que não podem ser convertidos.
        render json: {
          error: "O valor do pagamento é inválido."
        }, status: :unprocessable_entity
      end

      # Lista os pagamentos cadastrados.
      def index
        # Inicia a consulta ordenando os pagamentos mais recentes primeiro.
        payments = Payment.order(created_at: :desc)

        # Aplica o filtro por status, quando informado.
        if params[:status].present?
          unless Payment::STATUSES.include?(params[:status])
            return render json: {
              error: "Status de pagamento inválido.",
              allowed_statuses: Payment::STATUSES
            }, status: :unprocessable_entity
          end

          payments = payments.where(status: params[:status])
        end

        # Limita a quantidade de registros retornados.
        limit = params[:limit].present? ? params[:limit].to_i : 50
        limit = limit.clamp(1, 100)

        # Retorna a lista de pagamentos.
        render json: {
          payments: payments.limit(limit).map { |payment| serialize_payment(payment) },
          total: payments.count
        }, status: :ok
      end

      # Consulta um pagamento específico pelo identificador local.
      def show
        # Localiza o pagamento no banco de dados.
        payment = Payment.find_by(id: params[:id])

        # Retorna 404 quando o pagamento não existe.
        return render json: {
          error: "Pagamento não encontrado."
        }, status: :not_found unless payment

        # Retorna os dados do pagamento encontrado.
        render json: serialize_payment(payment), status: :ok
      end

      private

      # Define os campos aceitos na criação de um pagamento.
      def payment_params
        params.require(:payment).permit(
          :amount,             # Valor do pagamento.
          :currency,           # Moeda utilizada.
          :payment_method,     # Método de pagamento.
          :description,        # Descrição do pagamento.
          :customer_email,     # E-mail do cliente.
          :external_reference  # Referência externa do pedido.
        )
      end

      # Define os dados que podem ser expostos nas respostas da API.
      def serialize_payment(payment)
        {
          id: payment.id,                                                               # Identificador local do pagamento.
          amount: format("%.2f", payment.amount_cents / 100.0),                         # Valor convertido de centavos para reais.
          currency: payment.currency,                                                   # Moeda utilizada.
          provider: payment.provider,                                                   # Gateway responsável pelo pagamento.
          payment_method: payment.payment_method,                                       # Método de pagamento utilizado.
          status: payment.status,                                                       # Status atual do pagamento.
          description: payment.description,                                             # Descrição do pagamento.
          customer_email: payment.customer_email,                                       # E-mail do cliente.
          external_reference: payment.external_reference,                               # Referência externa do pedido.
          provider_payment_id: payment.provider_payment_id,                             # Identificador do pagamento no gateway.
          created_at: payment.created_at,                                               # Data de criação do pagamento.
          updated_at: payment.updated_at,                                               # Data da última atualização.
          status_history: payment.payment_status_histories.order(:created_at).map do |history|
            {
              from_status: history.from_status,  # Status anterior à alteração.
              to_status: history.to_status,      # Novo status registrado.
              reason: history.reason,            # Motivo da alteração.
              created_at: history.created_at     # Data e hora do registro.
            }
          end
        }
      end
    end
  end
end
