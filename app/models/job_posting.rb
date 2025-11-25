class JobPosting < ApplicationRecord
  belongs_to :company
  has_many :job_matches, dependent: :destroy

  validates :external_id, presence: true, uniqueness: { scope: :company_id }
  validates :title, presence: true
  validates :url, presence: true

  enum :remote_type, {
    remote: "remote",
    hybrid: "hybrid",
    onsite: "onsite",
    unspecified: "unspecified"
  }, default: "unspecified", validate: true, prefix: true

  enum :seniority, {
    entry: "entry",
    mid: "mid",
    senior: "senior",
    staff: "staff",
    principal: "principal",
    unspecified: "unspecified"
  }, default: "unspecified", validate: true, prefix: true
end
