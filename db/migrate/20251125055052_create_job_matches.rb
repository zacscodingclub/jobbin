class CreateJobMatches < ActiveRecord::Migration[8.0]
  def change
    create_table :job_matches do |t|
      t.references :user, null: false, foreign_key: true
      t.references :job_posting, null: false, foreign_key: true
      t.references :job_criteria, null: false, foreign_key: true
      t.datetime :matched_at, null: false
      t.boolean :seen, null: false, default: false
      t.boolean :hidden, null: false, default: false
      t.datetime :notified_at

      t.timestamps
    end

    add_index :job_matches, [:user_id, :job_posting_id, :job_criteria_id],
              unique: true,
              name: "index_job_matches_on_user_posting_criteria"
    add_index :job_matches, [:user_id, :seen]
    add_index :job_matches, [:user_id, :hidden]
    add_index :job_matches, :notified_at
  end
end
