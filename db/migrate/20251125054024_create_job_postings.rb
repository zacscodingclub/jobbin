class CreateJobPostings < ActiveRecord::Migration[8.0]
  def change
    create_table :job_postings do |t|
      t.references :company, null: false, foreign_key: true
      t.string :external_id, null: false
      t.string :title, null: false
      t.string :location
      t.string :remote_type, default: "unspecified"
      t.string :seniority, default: "unspecified"
      t.string :department
      t.string :url, null: false
      t.text :description
      t.datetime :posted_at
      t.datetime :first_seen_at
      t.datetime :last_seen_at
      t.datetime :disappeared_at

      t.timestamps
    end

    add_index :job_postings, [:company_id, :external_id], unique: true
    add_index :job_postings, :remote_type
    add_index :job_postings, :seniority
    add_index :job_postings, :first_seen_at
  end
end
