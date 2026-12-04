# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_04_124530) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "payment_status_histories", force: :cascade do |t|
    t.bigint "payment_id", null: false
    t.string "from_status"
    t.string "to_status", null: false
    t.text "reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["payment_id", "created_at"], name: "index_payment_status_histories_on_payment_and_date"
    t.index ["payment_id"], name: "index_payment_status_histories_on_payment_id"
  end

  create_table "payments", force: :cascade do |t|
    t.bigint "amount_cents", null: false
    t.string "currency", default: "BRL", null: false
    t.string "provider", null: false
    t.string "payment_method", null: false
    t.string "status", default: "pending", null: false
    t.text "description"
    t.string "customer_email"
    t.string "external_reference"
    t.string "provider_payment_id"
    t.string "idempotency_key"
    t.jsonb "provider_response", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["external_reference"], name: "index_payments_on_external_reference"
    t.index ["idempotency_key"], name: "index_payments_on_idempotency_key", unique: true, where: "(idempotency_key IS NOT NULL)"
    t.index ["provider", "provider_payment_id"], name: "index_payments_on_provider_and_provider_payment_id", unique: true, where: "(provider_payment_id IS NOT NULL)"
    t.index ["status"], name: "index_payments_on_status"
    t.check_constraint "amount_cents > 0", name: "payments_amount_cents_positive"
  end

  add_foreign_key "payment_status_histories", "payments"
end
