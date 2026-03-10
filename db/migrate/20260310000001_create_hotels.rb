class CreateHotels < ActiveRecord::Migration[8.0]
  def change
    create_table :hotels do |t|
      t.string :name,     null: false
      t.text   :address,  null: false
      t.string :phone,    null: false
      t.string :email,    null: false
      t.string :timezone, null: false, default: "UTC"

      t.timestamps
    end

    add_index :hotels, :email, unique: true
  end
end
