require "test_helper"

class JobMatchTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email_address: "user@example.com", password: "password123", password_confirmation: "password123")
    @company = Company.create!(
      name: "Acme Corp",
      careers_url: "https://acme.com/careers",
      scraper_type: "greenhouse"
    )
    @job_posting = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Senior Software Engineer",
      url: "https://acme.com/jobs/123"
    )
    @job_criteria = JobCriteria.create!(
      user: @user,
      name: "Senior Engineering Roles"
    )
  end

  test "should be valid with required attributes" do
    match = JobMatch.new(
      user: @user,
      job_posting: @job_posting,
      job_criteria: @job_criteria
    )
    assert match.valid?
  end

  test "should require user" do
    match = JobMatch.new(job_posting: @job_posting, job_criteria: @job_criteria)
    assert_not match.valid?
  end

  test "should require job_posting" do
    match = JobMatch.new(user: @user, job_criteria: @job_criteria)
    assert_not match.valid?
  end

  test "should require job_criteria" do
    match = JobMatch.new(user: @user, job_posting: @job_posting)
    assert_not match.valid?
  end

  test "should default seen to false" do
    match = JobMatch.create!(
      user: @user,
      job_posting: @job_posting,
      job_criteria: @job_criteria
    )
    assert_not match.seen?
  end

  test "should default hidden to false" do
    match = JobMatch.create!(
      user: @user,
      job_posting: @job_posting,
      job_criteria: @job_criteria
    )
    assert_not match.hidden?
  end

  test "should set matched_at on creation" do
    match = JobMatch.create!(
      user: @user,
      job_posting: @job_posting,
      job_criteria: @job_criteria
    )
    assert_not_nil match.matched_at
  end

  test "should enforce unique user-job_posting-job_criteria combination" do
    JobMatch.create!(
      user: @user,
      job_posting: @job_posting,
      job_criteria: @job_criteria
    )

    duplicate = JobMatch.new(
      user: @user,
      job_posting: @job_posting,
      job_criteria: @job_criteria
    )
    assert_not duplicate.valid?
  end
end
