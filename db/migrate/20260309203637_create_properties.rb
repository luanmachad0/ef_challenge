class CreateProperties < ActiveRecord::Migration[8.1]
  def change
    create_table :properties do |t|
      t.integer :listing_number
      t.string :public_title
      t.decimal :listing_price
      t.string :listing_status
      t.text :summary
      t.string :hubspot_deal_id

      t.timestamps
    end
  end
end
