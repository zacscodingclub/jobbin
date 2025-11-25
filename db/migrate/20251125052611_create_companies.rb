class CreateCompanies < ActiveRecord::Migration[8.0]
  def change
    create_table :companies do |t|
      t.string :name, null: false
      t.string :careers_url, null: false
      t.string :scraper_type, null: false
      t.integer :scrape_frequency, null: false, default: 6
      t.datetime :last_scraped_at
      t.boolean :active, null: false, default: true
      t.string :scraper_status

      t.timestamps
    end

    add_index :companies, :name
    add_index :companies, :active
  end
end
