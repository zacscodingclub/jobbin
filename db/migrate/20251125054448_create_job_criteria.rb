class CreateJobCriteria < ActiveRecord::Migration[8.0]
  def change
    create_table :job_criteria do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.text :title_keywords, array: true, default: []
      t.text :locations, array: true, default: []
      t.text :remote_types, array: true, default: []
      t.text :seniority_levels, array: true, default: []
      t.text :departments, array: true, default: []
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :job_criteria, :active
  end
end
