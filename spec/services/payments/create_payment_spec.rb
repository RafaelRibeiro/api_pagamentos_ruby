
# Testa o serviço responsável pela criação de pagamentos.
require "rails_helper"

RSpec.describe Payments::CreatePayment do
  # Define uma resposta de sucesso simulada pelo gateway.
  let(:gateway_response) do
    double(
      "GatewayResponse",
      body: {
        id: "gateway-payment-123",
        status: "approved",
        environment: "staging",
        simulated: true
      }.to_json,
      success?: true,
      status: 201
    )
  end

  # Define os dados utilizados na criação do pagamento.
  let(:payment_attributes) do
    {
      amount: 39.90,
      currency: "BRL",
      payment_method: "pix",
      description: "Pagamento de teste",
      customer_email: "cliente@example.com",
      external_reference: "pedido-123"
    }
  end

  # Cria uma instância do serviço com os dados de teste.
  subject(:service) { described_class.new(**payment_attributes) }

  before do
    # Simula um token para evitar dependência de credenciais reais.
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("JUNTOS_SE_FAZ_API_TOKEN").and_return("token-de-teste")

    # Simula a resposta HTTP do gateway sem realizar uma chamada externa.
    allow_any_instance_of(JuntosSeFaz::Client)
      .to receive(:create_payment)
      .and_return(gateway_response)
  end

  describe "#call" do
    context "quando o gateway aprova o pagamento" do
      it "cria o pagamento com os dados retornados pelo gateway" do
        # Executa o serviço.
        payment = service.call

        # Verifica os dados persistidos no banco.
        expect(payment).to be_persisted
        expect(payment.amount_cents).to eq(3990)
        expect(payment.currency).to eq("BRL")
        expect(payment.provider).to eq("JUNTOS_SE_FAZ")
        expect(payment.payment_method).to eq("pix")
        expect(payment.status).to eq("approved")
        expect(payment.provider_payment_id).to eq("gateway-payment-123")
      end

      it "indica que um novo pagamento foi criado" do
        # Executa o serviço.
        service.call

        # Confirma que o serviço identificou uma nova criação.
        expect(service.created).to be(true)
      end

      it "registra o histórico inicial e a aprovação do pagamento" do
        # Executa o serviço.
        payment = service.call

        # Recupera os registros de histórico em ordem cronológica.
        histories = payment.payment_status_histories.order(:created_at)

        # Verifica as duas etapas registradas.
        expect(histories.count).to eq(2)
        expect(histories.first.to_status).to eq("pending")
        expect(histories.second.from_status).to eq("pending")
        expect(histories.second.to_status).to eq("approved")
      end

      it "armazena a resposta original do gateway" do
        # Executa o serviço.
        payment = service.call

        # Verifica se a resposta foi armazenada em formato JSON.
        expect(payment.provider_response["id"]).to eq("gateway-payment-123")
        expect(payment.provider_response["simulated"]).to be(true)
      end
    end

    context "quando o gateway rejeita a solicitação" do
      it "registra a falha e lança um erro específico" do
        # Simula uma resposta HTTP de erro do gateway.
        rejected_response = double(
          "GatewayErrorResponse",
          body: { error: "Pagamento recusado" }.to_json,
          success?: false,
          status: 400
        )

        # Substitui a resposta de sucesso pela resposta de erro.
        allow_any_instance_of(JuntosSeFaz::Client)
          .to receive(:create_payment)
          .and_return(rejected_response)

        # Verifica se o serviço lança o erro específico.
        expect { service.call }
          .to raise_error(Payments::GatewayError) { |error|
            # Confirma que o pagamento continua persistido.
            expect(error.payment).to be_persisted
            expect(error.payment.status).to eq("failed")

            # Confirma que o histórico registra a falha.
            expect(error.payment.payment_status_histories.last.to_status).to eq("failed")

            # Confirma que a resposta original foi armazenada.
            expect(error.payment.provider_response["error"]).to eq("Pagamento recusado")
          }
      end
    end

    context "quando a chave de idempotência já foi utilizada" do
      it "retorna o pagamento existente sem criar outro" do
        # Cria previamente um pagamento com a chave informada.
        existing_payment = Payment.create!(
          amount_cents: 3990,
          currency: "BRL",
          provider: "JUNTOS_SE_FAZ",
          payment_method: "pix",
          status: "pending",
          idempotency_key: "chave-unica-123"
        )

        # Cria o serviço utilizando a mesma chave.
        service_with_key = described_class.new(
          **payment_attributes,
          idempotency_key: "chave-unica-123"
        )

        # Executa o serviço.
        result = service_with_key.call

        # Confirma que o pagamento existente foi reutilizado.
        expect(result.id).to eq(existing_payment.id)
        expect(Payment.count).to eq(1)
      end

      it "indica que nenhum novo pagamento foi criado" do
        # Cria previamente um pagamento com a chave informada.
        Payment.create!(
          amount_cents: 3990,
          currency: "BRL",
          provider: "JUNTOS_SE_FAZ",
          payment_method: "pix",
          status: "pending",
          idempotency_key: "chave-unica-123"
        )

        # Cria o serviço utilizando a mesma chave.
        service_with_key = described_class.new(
          **payment_attributes,
          idempotency_key: "chave-unica-123"
        )

        # Executa o serviço.
        service_with_key.call

        # Confirma que o pagamento foi reutilizado.
        expect(service_with_key.created).to be(false)
      end
    end

    context "quando o token do gateway não está configurado" do
      it "interrompe a operação com uma mensagem clara" do
        # Simula a ausência do token.
        allow(ENV).to receive(:[]).with("JUNTOS_SE_FAZ_API_TOKEN").and_return("")

        # Verifica se o serviço apresenta o erro esperado.
        expect { service.call }
          .to raise_error(RuntimeError, "Token do gateway Juntos Se Faz não configurado.")

        # Confirma que nenhum pagamento foi criado.
        expect(Payment.count).to eq(0)
      end
    end
  end
end
