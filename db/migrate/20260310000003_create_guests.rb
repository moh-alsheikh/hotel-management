class CreateGuests < ActiveRecord::Migration[8.0]
  def change
    create_table :guests do |t|
      t.string :first_name, null: false
      t.string :last_name,  null: false
      t.string :email,      null: false
      t.string :phone
      # id_type and id_number are intentionally nullable at creation time.
      # Guests can be registered during online booking before ID verification.
      # The application enforces their presence before a booking reaches checked_in.
      t.string :id_type
      t.string :id_number
      t.text   :notes

      t.timestamps
    end

    # Email is the guest identity anchor — must be unique
    add_index :guests, :email, unique: true
  end
end
