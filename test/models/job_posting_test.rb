require "test_helper"

class JobPostingTest < ActiveSupport::TestCase
  def setup
    @company = Company.create!(
      name: "Acme Corp",
      careers_url: "https://acme.com/careers",
      scraper_type: "greenhouse"
    )
  end

  test "should be valid with required attributes" do
    job = JobPosting.new(
      company: @company,
      external_id: "job-123",
      title: "Senior Software Engineer",
      url: "https://acme.com/jobs/123"
    )
    assert job.valid?
  end

  test "should require company" do
    job = JobPosting.new(external_id: "job-123", title: "Engineer", url: "https://acme.com/jobs/123")
    assert_not job.valid?
  end

  test "should require external_id" do
    job = JobPosting.new(company: @company, title: "Engineer", url: "https://acme.com/jobs/123")
    assert_not job.valid?
  end

  test "should require title" do
    job = JobPosting.new(company: @company, external_id: "job-123", url: "https://acme.com/jobs/123")
    assert_not job.valid?
  end

  test "should require url" do
    job = JobPosting.new(company: @company, external_id: "job-123", title: "Engineer")
    assert_not job.valid?
  end

  test "should enforce unique external_id per company" do
    JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Engineer",
      url: "https://acme.com/jobs/123"
    )

    duplicate = JobPosting.new(
      company: @company,
      external_id: "job-123",
      title: "Different Title",
      url: "https://acme.com/jobs/123"
    )
    assert_not duplicate.valid?
  end

  test "should allow same external_id for different companies" do
    other_company = Company.create!(
      name: "Other Corp",
      careers_url: "https://other.com/careers",
      scraper_type: "lever"
    )

    JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Engineer",
      url: "https://acme.com/jobs/123"
    )

    other_job = JobPosting.new(
      company: other_company,
      external_id: "job-123",
      title: "Engineer",
      url: "https://other.com/jobs/123"
    )
    assert other_job.valid?
  end

  test "should accept valid remote_type values" do
    %w[remote hybrid onsite unspecified].each do |type|
      job = JobPosting.new(
        company: @company,
        external_id: "job-#{type}",
        title: "Engineer",
        url: "https://acme.com/jobs/123",
        remote_type: type
      )
      assert job.valid?, "#{type} should be valid"
    end
  end

  test "should accept valid seniority values" do
    %w[entry mid senior staff principal unspecified].each do |level|
      job = JobPosting.new(
        company: @company,
        external_id: "job-#{level}",
        title: "Engineer",
        url: "https://acme.com/jobs/123",
        seniority: level
      )
      assert job.valid?, "#{level} should be valid"
    end
  end
end
