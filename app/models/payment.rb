
# Representa um pagamento armazenado no banco de dados.
class Payment < ApplicationRecord
  # Permite consultar todas as alterações de status deste pagamento.
  has_many :payment_status_histories, dependent: :destroy

  # Define os status possíveis para um pagamento.
  STATUSES = %w[pending approved declined failed].freeze

  # Define os provedores de pagamento aceitos pela aplicação.
  PROVIDERS = %w[JUNTOS_SE_FAZ].freeze

  # Define inicialmente os métodos de pagamento suportados.
  PAYMENT_METHODS = %w[pix].freeze

  # Exige que o valor seja informado, seja inteiro e maior que zero.
  validates :amount_cents,
            presence: true,
            numericality: {
              only_integer: true,
              greater_than: 0
            }

  # Define BRL como a moeda aceita nesta primeira versão.
  validates :currency,
            presence: true,
            inclusion: { in: %w[BRL] }

  # Garante que o provedor informado seja suportado.
  validates :provider,
            presence: true,
            inclusion: { in: PROVIDERS }

  # Garante que o método de pagamento seja suportado.
  validates :payment_method,
            presence: true,
            inclusion: { in: PAYMENT_METHODS }

  # Impede que um pagamento seja criado com status desconhecido.
  validates :status,
            presence: true,
            inclusion: { in: STATUSES }

  # Valida o formato do e-mail somente quando ele for informado.
  validates :customer_email,
            format: {
              with: URI::MailTo::EMAIL_REGEXP
            },
            allow_blank: true

  # Impede a reutilização de uma chave de idempotência.
  validates :idempotency_key,
            uniqueness: true,
            allow_nil: true

  # Impede identificadores duplicados dentro do mesmo provedor.
  validates :provider_payment_id,
            uniqueness: { scope: :provider },
            allow_nil: true

  # Limita o tamanho da descrição para evitar conteúdo excessivo.
  validates :description,
            length: { maximum: 500 },
            allow_blank: true
end
