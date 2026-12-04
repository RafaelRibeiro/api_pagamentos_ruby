
# Cria a tabela responsável por armazenar os pagamentos.
class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    # Cria a tabela principal de pagamentos.
    create_table :payments do |t|
      # Armazena o valor em centavos para evitar imprecisão decimal.
      t.bigint :amount_cents, null: false

      # Define a moeda utilizada no pagamento.
      t.string :currency, null: false, default: "BRL"

      # Identifica o gateway responsável pelo processamento.
      t.string :provider, null: false

      # Informa o método utilizado, como PIX ou cartão.
      t.string :payment_method, null: false

      # Armazena o status atual do pagamento.
      # Todo pagamento começa como pendente.
      t.string :status, null: false, default: "pending"

      # Guarda uma descrição opcional do pagamento.
      t.text :description

      # Armazena o e-mail do cliente, quando informado.
      t.string :customer_email

      # Identifica o pedido ou transação no sistema de origem.
      t.string :external_reference

      # Armazena o identificador retornado pelo gateway.
      t.string :provider_payment_id

      # Evita a criação duplicada de pagamentos em requisições repetidas.
      t.string :idempotency_key

      # Guarda a resposta original do gateway em formato JSON.
      t.jsonb :provider_response, null: false, default: {}

      # Cria created_at e updated_at automaticamente.
      t.timestamps
    end

    # Impede que o mesmo identificador de idempotência seja utilizado
    # em mais de um pagamento.
    add_index :payments, :idempotency_key,
              unique: true,
              where: "idempotency_key IS NOT NULL"

    # Impede duplicidade do identificador de pagamento dentro do mesmo gateway.
    add_index :payments, [:provider, :provider_payment_id],
              unique: true,
              where: "provider_payment_id IS NOT NULL",
              name: "index_payments_on_provider_and_provider_payment_id"

    # Acelera consultas e filtros por status.
    add_index :payments, :status

    # Facilita a localização de pagamentos pela referência externa.
    add_index :payments, :external_reference

    # Garante que o valor armazenado seja sempre positivo.
    add_check_constraint :payments,
                         "amount_cents > 0",
                         name: "payments_amount_cents_positive"
  end
end
