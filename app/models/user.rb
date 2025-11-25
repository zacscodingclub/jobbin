class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  has_many :user_companies, dependent: :destroy
  has_many :companies, through: :user_companies
  has_many :job_criteria, class_name: "JobCriteria", dependent: :destroy
  has_many :job_matches, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }
end
