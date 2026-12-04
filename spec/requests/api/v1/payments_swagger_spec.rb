
# Documenta e testa os endpoints de pagamentos utilizando o Rswag.
require "swagger_helper" # Carrega a integração do Rswag com o RSpec.

# Agrupa os testes de documentação dos endpoints da versão 1 da API.
RSpec.describe "API V1 - Payments", type: :request do
  # Cria um pagamento persistido para os cenários de consulta.
  let(:persisted_payment) do
    record = Payment.create!(
      amount_cents: 3990,                         # Valor do pagamento armazenado em centavos.
      currency: "BRL",                            # Moeda utilizada na transação.
      provider: "JUNTOS_SE_FAZ",                  # Gateway responsável pelo pagamento.
      payment_method: "pix",                      # Método utilizado no pagamento.
      status: "approved",                         # Status atual do pagamento.
      description: "Pagamento de teste",          # Descrição utilizada no cenário de teste.
      customer_email: "cliente@example.com",      # E-mail associado ao pagamento.
      external_reference: "pedido-123"            # Referência externa do pedido.
    )

    # Registra o primeiro status do pagamento no histórico.
    record.payment_status_histories.create!(
      from_status: nil,                           # Não existe status anterior na criação do histórico.
      to_status: "approved",                      # Status registrado para o pagamento.
      reason: "Pagamento aprovado no teste."      # Motivo da alteração de status.
    )

    record # Retorna o pagamento criado para ser utilizado pelo teste.
  end

  # Define os dados enviados na requisição de criação.
  let(:payment) do
    {
      payment: {                                  # Agrupa os atributos conforme exigido pelo controller.
        amount: 39.90,                            # Valor financeiro do pagamento.
        currency: "BRL",                          # Moeda utilizada na transação.
        payment_method: "pix",                    # Método de pagamento solicitado.
        description: "Pagamento do pedido 123",   # Descrição do pagamento.
        customer_email: "cliente@example.com",    # E-mail do cliente.
        external_reference: "pedido-123"          # Referência externa do pedido.
      }
    }
  end

  # Define o domínio utilizado nas requisições de teste.
  before do
    host! "localhost" # Evita problemas com a proteção de hosts do Rails.
  end

  # Agrupa os endpoints responsáveis pelas operações sobre pagamentos.
  path "/api/v1/payments" do

    # Documenta e testa a criação de um novo pagamento.
    post "Cria um pagamento" do
      tags "Payments"                 # Agrupa o endpoint na seção Payments do Swagger.
      consumes "application/json"     # Informa que a API recebe dados em JSON.
      produces "application/json"     # Informa que a API retorna dados em JSON.

      # Documenta a chave opcional utilizada para evitar pagamentos duplicados.
      parameter name: "Idempotency-Key",
                in: :header,           # Indica que o parâmetro é enviado no cabeçalho HTTP.
                required: false,       # Permite criar pagamentos sem informar a chave.
                schema: {
                  type: :string        # Define o formato da chave como texto.
                },
                description: "Chave única para evitar pagamentos duplicados."

      # Documenta a estrutura JSON recebida pela API.
      parameter name: :payment,
                in: :body,             # Indica que os dados são enviados no corpo da requisição.
                required: true,        # Exige o envio do objeto payment.
                schema: {
                  type: :object,       # Define o corpo da requisição como um objeto JSON.
                  properties: {
                    payment: {
                      type: :object,   # Agrupa os atributos dentro do objeto payment.
                      properties: {
                        amount: {
                          type: :number,       # Define o valor financeiro como número.
                          example: 39.90       # Apresenta um valor de exemplo.
                        },
                        currency: {
                          type: :string,       # Define a moeda como texto.
                          example: "BRL"       # Apresenta a moeda aceita pela aplicação.
                        },
                        payment_method: {
                          type: :string,       # Define o método de pagamento como texto.
                          example: "pix"       # Apresenta o método suportado.
                        },
                        description: {
                          type: :string,       # Define a descrição como texto.
                          example: "Pagamento do pedido 123"
                        },
                        customer_email: {
                          type: :string,       # Define o e-mail do cliente como texto.
                          example: "cliente@example.com"
                        },
                        external_reference: {
                          type: :string,       # Define a referência externa como texto.
                          example: "pedido-123"
                        }
                      },
                      required: ["amount"]    # Define o valor como atributo obrigatório no objeto payment.
                    }
                  },
                  required: ["payment"]       # Exige o objeto payment no corpo da requisição.
                }

      # Documenta a resposta HTTP 201, retornada quando o pagamento é criado.
      response "201", "Pagamento criado" do
        # Simula a execução do serviço sem realizar uma chamada ao gateway externo.
        let(:service) do
          instance_double(
            Payments::CreatePayment,           # Define a classe cuja instância será simulada.
            call: persisted_payment,            # Retorna o pagamento persistido quando o serviço é executado.
            created: true                       # Informa que um novo pagamento foi criado.
          )
        end

        # Substitui a inicialização real do serviço pela instância simulada.
        before do
          allow(Payments::CreatePayment).to receive(:new).and_return(service)
        end

        # Executa a requisição e valida os dados da resposta.
        run_test! do |response|
          body = JSON.parse(response.body)       # Converte a resposta JSON em um objeto Ruby.

          expect(body["id"]).to eq(persisted_payment.id) # Confirma o identificador do pagamento.
          expect(body["amount"]).to eq("39.90")          # Confirma o valor formatado em reais.
          expect(body["status"]).to eq("approved")       # Confirma o status retornado.
        end
      end

      # Documenta a resposta HTTP 200, retornada quando a chave de idempotência já foi utilizada.
      response "200", "Pagamento existente retornado por idempotência" do
        # Simula o retorno de um pagamento já existente.
        let(:service) do
          instance_double(
            Payments::CreatePayment,           # Define a classe cuja instância será simulada.
            call: persisted_payment,            # Retorna o pagamento que já existe.
            created: false                      # Informa que nenhum novo pagamento foi criado.
          )
        end

        # Informa uma chave de idempotência já utilizada.
        let(:"Idempotency-Key") { "chave-unica-123" }

        # Substitui a inicialização real do serviço pela instância simulada.
        before do
          allow(Payments::CreatePayment).to receive(:new).and_return(service)
        end

        run_test! # Executa a requisição e valida a resposta HTTP 200.
      end

      # Documenta a resposta HTTP 400, retornada quando o objeto payment não é enviado.
      response "400", "Parâmetros obrigatórios ausentes" do
        let(:payment) { {} } # Envia um objeto vazio para provocar a ausência do parâmetro payment.

        run_test! # Executa a requisição e valida a resposta HTTP 400.
      end

      # Documenta a resposta HTTP 422, retornada quando os dados não passam pelas validações.
      response "422", "Dados de pagamento inválidos" do
        # Cria uma instância simulada do serviço de pagamentos.
        let(:service) do
          instance_double(Payments::CreatePayment)
        end

        # Simula uma falha de validação durante a criação do pagamento.
        before do
          allow(service).to receive(:call)
            .and_raise(ActiveRecord::RecordInvalid.new(Payment.new)) # Simula um erro de validação do Active Record.

          allow(Payments::CreatePayment).to receive(:new).and_return(service) # Injeta o serviço simulado.
        end

        run_test! # Executa a requisição e valida a resposta HTTP 422.
      end

      # Documenta a resposta HTTP 502, retornada quando o gateway rejeita o pagamento.
      response "502", "Gateway rejeitou a solicitação" do
        # Cria um pagamento com status de falha para representar a rejeição do gateway.
        let(:failed_payment) do
          Payment.create!(
            amount_cents: 3990,                  # Valor do pagamento armazenado em centavos.
            currency: "BRL",                     # Moeda utilizada.
            provider: "JUNTOS_SE_FAZ",           # Gateway responsável pelo pagamento.
            payment_method: "pix",               # Método de pagamento utilizado.
            status: "failed"                     # Status que representa a falha.
          )
        end

        # Cria uma instância simulada do serviço de pagamentos.
        let(:service) do
          instance_double(Payments::CreatePayment)
        end

        # Simula a rejeição do pagamento pelo gateway.
        before do
          allow(service).to receive(:call)
            .and_raise(Payments::GatewayError.new(failed_payment)) # Simula o erro retornado pelo gateway.

          allow(Payments::CreatePayment).to receive(:new).and_return(service) # Injeta o serviço simulado.
        end

        run_test! # Executa a requisição e valida a resposta HTTP 502.
      end

      # Documenta a resposta HTTP 503, retornada quando o token do gateway não está configurado.
      response "503", "Integração com o gateway indisponível" do
        # Cria uma instância simulada do serviço de pagamentos.
        let(:service) do
          instance_double(Payments::CreatePayment)
        end

        # Simula a ausência das credenciais necessárias para acessar o gateway.
        before do
          allow(service).to receive(:call)
            .and_raise(RuntimeError, "Token do gateway não configurado.") # Simula a falha de configuração do token.

          allow(Payments::CreatePayment).to receive(:new).and_return(service) # Injeta o serviço simulado.
        end

        # Executa a requisição e valida a resposta HTTP 503.
        run_test! do |response|
          body = JSON.parse(response.body) # Converte a resposta JSON em um objeto Ruby.

          expect(body["error"]).to eq("Integração com o gateway indisponível.") # Confirma a mensagem de erro.
        end
      end
    end

    # Documenta e testa a consulta da lista de pagamentos.
    get "Lista os pagamentos" do
      tags "Payments"                 # Agrupa o endpoint na seção Payments do Swagger.
      produces "application/json"     # Informa que a resposta será retornada em JSON.

      # Documenta o filtro opcional por status do pagamento.
      parameter name: :status,
                in: :query,             # Indica que o parâmetro é enviado na URL.
                required: false,        # Permite consultar sem aplicar um filtro.
                schema: {
                  type: :string,        # Define o status como texto.
                  enum: %w[pending approved declined failed] # Lista os status aceitos pela aplicação.
                },
                description: "Filtra os pagamentos pelo status."

      # Documenta o limite máximo de registros retornados.
      parameter name: :limit,
                in: :query,             # Indica que o parâmetro é enviado na URL.
                required: false,        # Permite utilizar o limite padrão.
                schema: {
                  type: :integer,       # Define o limite como número inteiro.
                  minimum: 1,           # Estabelece a quantidade mínima de registros.
                  maximum: 100,         # Estabelece a quantidade máxima de registros.
                  default: 50           # Define o limite utilizado quando não informado.
                },
                description: "Quantidade máxima de pagamentos retornados."

      # Documenta a resposta HTTP 200, retornada quando a consulta é realizada.
      response "200", "Lista de pagamentos retornada" do
        # Garante que exista um pagamento para a consulta.
        before do
          persisted_payment
        end

        # Executa a requisição e verifica a estrutura da resposta.
        run_test! do |response|
          body = JSON.parse(response.body) # Converte a resposta JSON em um objeto Ruby.

          expect(body).to have_key("payments") # Confirma a presença da lista de pagamentos.
          expect(body).to have_key("total")    # Confirma a presença da quantidade total.
          expect(body["payments"]).to be_an(Array) # Confirma que payments é um array.
        end
      end

      # Documenta a resposta HTTP 422, retornada quando o filtro de status é inválido.
      response "422", "Status informado é inválido" do
        let(:status) { "cancelled" } # Informa um status que não é aceito pela aplicação.

        run_test! # Executa a requisição e valida a resposta HTTP 422.
      end
    end
  end

  # Documenta o endpoint responsável por consultar um pagamento específico.
  path "/api/v1/payments/{id}" do
    get "Consulta um pagamento específico" do
      tags "Payments"                 # Agrupa o endpoint na seção Payments do Swagger.
      produces "application/json"     # Informa que a resposta será retornada em JSON.

      # Documenta o identificador local utilizado para localizar o pagamento.
      parameter name: :id,
                in: :path,              # Indica que o identificador faz parte da URL.
                required: true,         # Exige o identificador para realizar a consulta.
                schema: {
                  type: :integer        # Define o identificador como número inteiro.
                },
                description: "Identificador local do pagamento."

      # Documenta a resposta HTTP 200, retornada quando o pagamento é encontrado.
      response "200", "Pagamento encontrado" do
        let(:id) { persisted_payment.id } # Utiliza o identificador do pagamento criado para o teste.

        # Executa a requisição e verifica os dados retornados.
        run_test! do |response|
          body = JSON.parse(response.body) # Converte a resposta JSON em um objeto Ruby.

          expect(body["id"]).to eq(persisted_payment.id) # Confirma o identificador do pagamento.
          expect(body).to have_key("status_history")     # Confirma a presença do histórico de status.
        end
      end

      # Documenta a resposta HTTP 404, retornada quando o pagamento não existe.
      response "404", "Pagamento não encontrado" do
        let(:id) { 999999 } # Utiliza um identificador inexistente para simular a consulta.

        run_test! # Executa a requisição e valida a resposta HTTP 404.
      end
    end
  end
end
