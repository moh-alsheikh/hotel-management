# frozen_string_literal: true

class CreatePayments < ActiveRecord::Migration[8.0]
  def change
    create_table :payments do |t|
      t.references :booking,     null: false, foreign_key: true
      t.references :received_by, null: false, foreign_key: { to_table: :users }
      t.decimal    :amount,      null: false, precision: 10, scale: 2
      t.string     :payment_method, null: false
      t.datetime   :payment_date,   null: false, default: -> { 'CURRENT_TIMESTAMP' }
      t.text       :notes
      t.string     :status,         null: false, default: 'completed'

      t.timestamps
    end

    add_index :payments, [ :booking_id, :payment_date ]
    add_index :payments, :status
    add_index :payments, :payment_date

    add_check_constraint :payments,
      "amount > 0",
      name: "check_payment_amount_positive"
  end
end
