
# Testa os endpoints HTTP responsáveis pelas operações de pagamento.
require "rails_helper"

RSpec.describe "API V1 - Payments", type: :request do
  # Define o endereço utilizado nos testes.
  let(:endpoint) { "/api/v1/payments" }

  # Define um domínio permitido pela proteção de hosts do Rails.
  before do
    host! "localhost"
  end

  # Cria um pagamento persistido para os testes de consulta e criação.
  let(:payment) do
    record = Payment.create!(
      amount_cents: 3990,                         # Valor armazenado em centavos.
      currency: "BRL",                            # Moeda utilizada.
      provider: "JUNTOS_SE_FAZ",                  # Gateway responsável.
      payment_method: "pix",                      # Método de pagamento.
      status: "approved",                         # Status atual.
      description: "Pagamento de teste",          # Descrição do pagamento.
      customer_email: "cliente@example.com",      # E-mail do cliente.
      external_reference: "pedido-123"            # Referência do pedido.
    )

    # Registra o primeiro status no histórico do pagamento.
    record.payment_status_histories.create!(
      from_status: nil,
      to_status: "approved",
      reason: "Pagamento aprovado no teste."
    )

    record
  end

  describe "POST /api/v1/payments" do
    context "quando os dados são válidos" do
      it "retorna HTTP 201 e os dados do pagamento criado" do
        # Simula a execução do serviço sem chamar o gateway real.
        service = instance_double(
          Payments::CreatePayment,
          call: payment,
          created: true
        )
        allow(Payments::CreatePayment).to receive(:new).and_return(service)

        # Envia uma requisição para criar o pagamento.
        post endpoint, params: {
          payment: {
            amount: 39.90,
            currency: "BRL",
            payment_method: "pix",
            description: "Pagamento de teste",
            customer_email: "cliente@example.com",
            external_reference: "pedido-123"
          }
        }, as: :json

        # Verifica o código HTTP e os dados retornados.
        expect(response).to have_http_status(:created)
        expect(response.parsed_body["id"]).to eq(payment.id)
        expect(response.parsed_body["amount"]).to eq("39.90")
        expect(response.parsed_body["status"]).to eq("approved")
      end

      context "quando a chave de idempotência já foi utilizada" do
        it "retorna HTTP 200 e reutiliza o pagamento existente" do
          # Simula o serviço retornando um pagamento já existente.
          service = instance_double(
            Payments::CreatePayment,
            call: payment,
            created: false
          )
  
          # Substitui a execução real do serviço pela simulação.
          allow(Payments::CreatePayment).to receive(:new).and_return(service)
  
          # Envia uma nova requisição utilizando a chave já utilizada.
          post endpoint,
               params: {
                 payment: {
                   amount: 39.90,
                   currency: "BRL",
                   payment_method: "pix"
                 }
               },
               headers: {
                 "Idempotency-Key" => "chave-unica-123"
               },
               as: :json
  
          # Confirma que a API retornou HTTP 200.
          expect(response).to have_http_status(:ok)
  
          # Confirma que o pagamento existente foi retornado.
          expect(response.parsed_body["id"]).to eq(payment.id)
        end
      end
    end

    context "quando o objeto payment não é enviado" do
      it "retorna HTTP 400" do
        # Envia uma requisição sem os parâmetros obrigatórios.
        post endpoint, params: {}, as: :json

        # Verifica se a API informa o erro de parâmetros ausentes.
        expect(response).to have_http_status(:bad_request)
        expect(response.parsed_body["error"]).to eq("Parâmetros obrigatórios ausentes.")
      end
    end

    context "quando ocorre um erro de validação" do
      it "retorna HTTP 422" do
        # Prepara um registro inválido para simular a falha de validação.
        invalid_payment = Payment.new
        service = instance_double(Payments::CreatePayment)

        # Simula o serviço lançando um erro de validação do Active Record.
        allow(service).to receive(:call)
          .and_raise(ActiveRecord::RecordInvalid.new(invalid_payment))

        allow(Payments::CreatePayment).to receive(:new).and_return(service)

        # Envia uma requisição de criação.
        post endpoint, params: {
          payment: {
            amount: 39.90
          }
        }, as: :json

        # Verifica se a API retorna os erros de validação.
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body["error"]).to eq("Não foi possível criar o pagamento.")
      end
    end


    context "quando o gateway rejeita a solicitação" do
      it "retorna HTTP 502 e informa o pagamento que apresentou falha" do
        # Simula um pagamento persistido com status de falha.
        failed_payment = payment
        failed_payment.update!(status: "failed")

        # Simula o erro específico lançado pelo serviço.
        gateway_error = Payments::GatewayError.new(failed_payment)

        # Simula a execução do serviço lançando o erro do gateway.
        service = instance_double(Payments::CreatePayment)

        allow(service).to receive(:call).and_raise(gateway_error)
        allow(Payments::CreatePayment).to receive(:new).and_return(service)

        # Envia uma requisição para criar o pagamento.
        post endpoint, params: {
          payment: {
            amount: 39.90,
            payment_method: "pix"
          }
        }, as: :json

        # Verifica se a API informa a falha do gateway.
        expect(response).to have_http_status(:bad_gateway)
        expect(response.parsed_body["error"])
          .to eq("O gateway rejeitou a solicitação de pagamento.")

        # Confirma que o identificador e o status do pagamento foram retornados.
        expect(response.parsed_body["payment_id"]).to eq(failed_payment.id)
        expect(response.parsed_body["status"]).to eq("failed")
      end
    end

  end

  describe "GET /api/v1/payments" do
    before do
      # Garante que exista um pagamento para as consultas.
      payment
    end

    it "retorna a lista de pagamentos" do
      # Consulta os pagamentos cadastrados.
      get endpoint

      # Verifica a resposta e a quantidade de registros.
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["payments"].length).to eq(1)
      expect(response.parsed_body["total"]).to eq(1)
    end

    it "filtra os pagamentos pelo status informado" do
      # Consulta somente pagamentos aprovados.
      get endpoint, params: { status: "approved" }
    
      # Verifica se o filtro foi aplicado corretamente.
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["payments"].length).to eq(1)
      expect(response.parsed_body["payments"].first["status"]).to eq("approved")
    end

    it "retorna HTTP 422 quando o status informado é inválido" do
      # Consulta utilizando um status que não é aceito pela aplicação.
      get endpoint, params: { status: "cancelled" }

      # Verifica se a API informa os status permitidos.
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body["error"]).to eq("Status de pagamento inválido.")
    end
  end

  describe "GET /api/v1/payments/:id" do
    it "retorna os dados de um pagamento existente" do
      # Consulta o pagamento pelo identificador local.
      get "#{endpoint}/#{payment.id}"

      # Verifica os dados retornados pela API.
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["id"]).to eq(payment.id)
      expect(response.parsed_body["status"]).to eq("approved")
      expect(response.parsed_body["status_history"].length).to eq(1)
    end

    it "retorna HTTP 404 quando o pagamento não existe" do
      # Consulta um identificador que não está cadastrado.
      get "#{endpoint}/999999"

      # Verifica se a API informa que o pagamento não foi encontrado.
      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body["error"]).to eq("Pagamento não encontrado.")
    end
  end
end
