require 'rails_helper'

# Agrupa os testes relacionados ao model PaymentStatusHistory.
RSpec.describe PaymentStatusHistory, type: :model do
  # Cria um pagamento válido para associar aos registros de histórico.
  let(:payment) do
    Payment.create!(
      amount_cents: 15000,
      currency: 'BRL',
      provider: 'JUNTOS_SE_FAZ',
      payment_method: 'pix',
      status: 'pending',
      description: 'Pagamento de teste',
      customer_email: 'cliente@teste.com',
      external_reference: 'pedido-historico-001'
    )
  end

  # Define os dados padrão para criar um histórico válido.
  let(:history_attributes) do
    {
      payment: payment,
      from_status: nil,
      to_status: 'pending',
      reason: 'Criação inicial do pagamento'
    }
  end

  # Cria um histórico com os dados padrão.
  subject(:history) { described_class.new(history_attributes) }

  describe 'associations' do
    it 'belongs to a payment' do
      expect(history.payment).to eq(payment)
    end

    it 'is accessible through the payment' do
      history.save!

      expect(payment.payment_status_histories).to include(history)
    end
  end

  describe 'validations' do
    context 'when the history has valid attributes' do
      it 'is valid' do
        expect(history).to be_valid
      end
    end

    context 'when the payment is missing' do
      it 'is invalid without a payment' do
        history.payment = nil

        expect(history).not_to be_valid
      end
    end

    context 'when the destination status is invalid' do
      it 'rejects unknown statuses' do
        history.to_status = 'unknown'

        expect(history).not_to be_valid
      end

      it 'requires a destination status' do
        history.to_status = nil

        expect(history).not_to be_valid
      end
    end

    context 'when the previous status is invalid' do
      it 'rejects unknown previous statuses' do
        history.from_status = 'unknown'

        expect(history).not_to be_valid
      end
    end

    context 'when the statuses are equal' do
      it 'rejects an unchanged status' do
        history.from_status = 'pending'
        history.to_status = 'pending'

        expect(history).not_to be_valid
      end
    end

    context 'when the reason is too long' do
      it 'rejects reasons longer than 1000 characters' do
        history.reason = 'a' * 1001

        expect(history).not_to be_valid
      end

      it 'allows an empty reason' do
        history.reason = nil

        expect(history).to be_valid
      end
    end
  end
end