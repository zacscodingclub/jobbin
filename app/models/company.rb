class Company < ApplicationRecord
  has_many :job_postings, dependent: :destroy
  has_many :user_companies, dependent: :destroy
  has_many :users, through: :user_companies

  validates :name, presence: true
  validates :careers_url, presence: true
  validates :scraper_type, presence: true
  validates :scrape_frequency, presence: true, numericality: { greater_than: 0 }
end
