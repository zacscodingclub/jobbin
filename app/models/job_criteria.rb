class JobCriteria < ApplicationRecord
  belongs_to :user
  has_many :job_matches, dependent: :destroy

  validates :name, presence: true

  # PostgreSQL array columns
  attribute :title_keywords, :string, array: true, default: []
  attribute :locations, :string, array: true, default: []
  attribute :remote_types, :string, array: true, default: []
  attribute :seniority_levels, :string, array: true, default: []
  attribute :departments, :string, array: true, default: []
end
