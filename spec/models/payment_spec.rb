
require 'rails_helper'

# Agrupa os testes relacionados ao model Payment.
RSpec.describe Payment, type: :model do
  # Define os dados padrão para criar um pagamento válido.
  let(:payment_attributes) do
    {
      amount_cents: 15000,
      currency: 'BRL',
      provider: 'JUNTOS_SE_FAZ',
      payment_method: 'pix',
      status: 'pending',
      description: 'Pagamento de teste',
      customer_email: 'cliente@teste.com',
      external_reference: 'pedido-001'
    }
  end

  # Cria um pagamento válido para os testes que precisam de um registro salvo.
  subject(:payment) { described_class.new(payment_attributes) }

  describe 'validations' do
    context 'when the payment has valid attributes' do
      it 'is valid' do
        expect(payment).to be_valid
      end
    end

    context 'when the amount is invalid' do
      it 'rejects an amount of zero' do
        payment.amount_cents = 0

        expect(payment).not_to be_valid
      end

      it 'rejects a negative amount' do
        payment.amount_cents = -100

        expect(payment).not_to be_valid
      end

      it 'rejects a decimal amount' do
        payment.amount_cents = 100.50

        expect(payment).not_to be_valid
      end

      it 'requires an amount' do
        payment.amount_cents = nil

        expect(payment).not_to be_valid
      end
    end

    context 'when the currency is invalid' do
      it 'rejects currencies other than BRL' do
        payment.currency = 'USD'

        expect(payment).not_to be_valid
      end
    end

    context 'when the provider is invalid' do
      it 'rejects unsupported providers' do
        payment.provider = 'UNKNOWN'

        expect(payment).not_to be_valid
      end
    end

    context 'when the payment method is invalid' do
      it 'rejects unsupported payment methods' do
        payment.payment_method = 'credit_card'

        expect(payment).not_to be_valid
      end
    end

    context 'when the status is invalid' do
      it 'rejects unknown statuses' do
        payment.status = 'unknown'

        expect(payment).not_to be_valid
      end
    end

    context 'when the customer email is invalid' do
      it 'rejects an invalid email address' do
        payment.customer_email = 'email-invalido'

        expect(payment).not_to be_valid
      end

      it 'allows an empty email address' do
        payment.customer_email = nil

        expect(payment).to be_valid
      end
    end

    context 'when the description is too long' do
      it 'rejects descriptions longer than 500 characters' do
        payment.description = 'a' * 501

        expect(payment).not_to be_valid
      end
    end

    context 'when the idempotency key is duplicated' do
      it 'rejects a key already used by another payment' do
        described_class.create!(
          payment_attributes.merge(idempotency_key: 'request-123')
        )

        duplicate_payment = described_class.new(
          payment_attributes.merge(idempotency_key: 'request-123')
        )

        expect(duplicate_payment).not_to be_valid
        expect(duplicate_payment.errors[:idempotency_key]).to be_present
      end
    end

    context 'when the provider payment ID is duplicated' do
      it 'rejects the same ID for the same provider' do
        described_class.create!(
          payment_attributes.merge(provider_payment_id: 'gateway-123')
        )

        duplicate_payment = described_class.new(
          payment_attributes.merge(provider_payment_id: 'gateway-123')
        )

        expect(duplicate_payment).not_to be_valid
        expect(duplicate_payment.errors[:provider_payment_id]).to be_present
      end
    end
  end

  describe 'default values' do
    it 'uses BRL as the default currency' do
      new_payment = described_class.new(
        payment_attributes.except(:currency)
      )

      expect(new_payment.currency).to eq('BRL')
    end

    it 'uses pending as the default status' do
      new_payment = described_class.new(
        payment_attributes.except(:status)
      )

      expect(new_payment.status).to eq('pending')
    end

    it 'uses an empty object as the default provider response' do
      expect(payment.provider_response).to eq({})
    end
  end
end
