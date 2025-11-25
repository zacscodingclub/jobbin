require "test_helper"

class JobCriteriaTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email_address: "user@example.com", password: "password123", password_confirmation: "password123")
  end

  test "should be valid with required attributes" do
    criteria = JobCriteria.new(
      user: @user,
      name: "Senior Engineering Roles"
    )
    assert criteria.valid?
  end

  test "should require user" do
    criteria = JobCriteria.new(name: "Engineering Roles")
    assert_not criteria.valid?
  end

  test "should require name" do
    criteria = JobCriteria.new(user: @user)
    assert_not criteria.valid?
  end

  test "should default active to true" do
    criteria = JobCriteria.create!(user: @user, name: "Engineering Roles")
    assert criteria.active?
  end

  test "should store title_keywords as array" do
    criteria = JobCriteria.create!(
      user: @user,
      name: "Engineering Roles",
      title_keywords: ["engineer", "software", "developer"]
    )
    assert_equal ["engineer", "software", "developer"], criteria.title_keywords
  end

  test "should store locations as array" do
    criteria = JobCriteria.create!(
      user: @user,
      name: "Engineering Roles",
      locations: ["San Francisco", "Remote", "New York"]
    )
    assert_equal ["San Francisco", "Remote", "New York"], criteria.locations
  end

  test "should store remote_types as array" do
    criteria = JobCriteria.create!(
      user: @user,
      name: "Engineering Roles",
      remote_types: ["remote", "hybrid"]
    )
    assert_equal ["remote", "hybrid"], criteria.remote_types
  end

  test "should store seniority_levels as array" do
    criteria = JobCriteria.create!(
      user: @user,
      name: "Engineering Roles",
      seniority_levels: ["senior", "staff", "principal"]
    )
    assert_equal ["senior", "staff", "principal"], criteria.seniority_levels
  end

  test "should store departments as array" do
    criteria = JobCriteria.create!(
      user: @user,
      name: "Engineering Roles",
      departments: ["Engineering", "Product"]
    )
    assert_equal ["Engineering", "Product"], criteria.departments
  end

  test "should allow empty arrays for optional filters" do
    criteria = JobCriteria.create!(
      user: @user,
      name: "All Jobs",
      title_keywords: [],
      locations: [],
      remote_types: [],
      seniority_levels: [],
      departments: []
    )
    assert criteria.valid?
  end
end
