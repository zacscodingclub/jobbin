class Company < ApplicationRecord
  validates :name, presence: true
  validates :careers_url, presence: true
  validates :scraper_type, presence: true
  validates :scrape_frequency, presence: true, numericality: { greater_than: 0 }
end
