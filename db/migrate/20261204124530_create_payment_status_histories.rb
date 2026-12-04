# Cria a tabela responsável por registrar o histórico dos pagamentos.
class CreatePaymentStatusHistories < ActiveRecord::Migration[8.1]
  def change
    # Cria a tabela de histórico de alterações de status.
    create_table :payment_status_histories do |t|
      # Relaciona cada histórico a um pagamento existente.
      t.references :payment,
                   null: false,
                   foreign_key: true,
                   index: true

      # Armazena o status anterior à alteração.
      # Será nulo quando for o primeiro registro do pagamento.
      t.string :from_status

      # Armazena o novo status do pagamento.
      t.string :to_status, null: false

      # Registra o motivo ou a origem da alteração.
      t.text :reason

      # Registra automaticamente a data e hora da alteração.
      t.timestamps
    end

    # Facilita a consulta do histórico de um pagamento em ordem cronológica.
    add_index :payment_status_histories,
              [:payment_id, :created_at],
              name: "index_payment_status_histories_on_payment_and_date"
  end
end