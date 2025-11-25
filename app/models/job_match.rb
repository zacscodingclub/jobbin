class JobMatch < ApplicationRecord
  belongs_to :user
  belongs_to :job_posting
  belongs_to :job_criteria, class_name: "JobCriteria"

  validates :user_id, uniqueness: { scope: [:job_posting_id, :job_criteria_id] }

  before_validation :set_matched_at, on: :create

  scope :new_matches, -> { where(seen: false) }
  scope :visible, -> { where(hidden: false) }
  scope :unnotified, -> { where(notified_at: nil) }

  private

  def set_matched_at
    self.matched_at ||= Time.current
  end
end
