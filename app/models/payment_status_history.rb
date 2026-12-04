# Representa uma alteração de status registrada para um pagamento.
class PaymentStatusHistory < ApplicationRecord
  # Define que cada registro de histórico pertence a um pagamento.
  belongs_to :payment

  # Define os status aceitos pelo sistema.
  STATUSES = %w[pending approved declined failed].freeze

  # Exige que o novo status seja informado e pertença à lista permitida.
  validates :to_status,
            presence: true,
            inclusion: { in: STATUSES }

  # Valida o status anterior somente quando ele estiver informado.
  validates :from_status,
            inclusion: { in: STATUSES },
            allow_nil: true

  # Limita o tamanho do motivo para evitar registros excessivamente grandes.
  validates :reason,
            length: { maximum: 1000 },
            allow_blank: true

  # Impede que o status anterior e o novo sejam iguais.
  validates :to_status,
            exclusion: { in: ->(history) { [history.from_status] } },
            if: -> { from_status.present? }
end