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

ActiveRecord::Schema[8.0].define(version: 2025_11_25_055052) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "companies", force: :cascade do |t|
    t.string "name", null: false
    t.string "careers_url", null: false
    t.string "scraper_type", null: false
    t.integer "scrape_frequency", default: 6, null: false
    t.datetime "last_scraped_at"
    t.boolean "active", default: true, null: false
    t.string "scraper_status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_companies_on_active"
    t.index ["name"], name: "index_companies_on_name"
  end

  create_table "job_criteria", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.text "title_keywords", default: [], array: true
    t.text "locations", default: [], array: true
    t.text "remote_types", default: [], array: true
    t.text "seniority_levels", default: [], array: true
    t.text "departments", default: [], array: true
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_job_criteria_on_active"
    t.index ["user_id"], name: "index_job_criteria_on_user_id"
  end

  create_table "job_matches", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "job_posting_id", null: false
    t.bigint "job_criteria_id", null: false
    t.datetime "matched_at", null: false
    t.boolean "seen", default: false, null: false
    t.boolean "hidden", default: false, null: false
    t.datetime "notified_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["job_criteria_id"], name: "index_job_matches_on_job_criteria_id"
    t.index ["job_posting_id"], name: "index_job_matches_on_job_posting_id"
    t.index ["notified_at"], name: "index_job_matches_on_notified_at"
    t.index ["user_id", "hidden"], name: "index_job_matches_on_user_id_and_hidden"
    t.index ["user_id", "job_posting_id", "job_criteria_id"], name: "index_job_matches_on_user_posting_criteria", unique: true
    t.index ["user_id", "seen"], name: "index_job_matches_on_user_id_and_seen"
    t.index ["user_id"], name: "index_job_matches_on_user_id"
  end

  create_table "job_postings", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.string "external_id", null: false
    t.string "title", null: false
    t.string "location"
    t.string "remote_type", default: "unspecified"
    t.string "seniority", default: "unspecified"
    t.string "department"
    t.string "url", null: false
    t.text "description"
    t.datetime "posted_at"
    t.datetime "first_seen_at"
    t.datetime "last_seen_at"
    t.datetime "disappeared_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id", "external_id"], name: "index_job_postings_on_company_id_and_external_id", unique: true
    t.index ["company_id"], name: "index_job_postings_on_company_id"
    t.index ["first_seen_at"], name: "index_job_postings_on_first_seen_at"
    t.index ["remote_type"], name: "index_job_postings_on_remote_type"
    t.index ["seniority"], name: "index_job_postings_on_seniority"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "user_companies", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "company_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_user_companies_on_company_id"
    t.index ["user_id", "company_id"], name: "index_user_companies_on_user_id_and_company_id", unique: true
    t.index ["user_id"], name: "index_user_companies_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "job_criteria", "users"
  add_foreign_key "job_matches", "job_criteria", column: "job_criteria_id"
  add_foreign_key "job_matches", "job_postings"
  add_foreign_key "job_matches", "users"
  add_foreign_key "job_postings", "companies"
  add_foreign_key "sessions", "users"
  add_foreign_key "user_companies", "companies"
  add_foreign_key "user_companies", "users"
end
