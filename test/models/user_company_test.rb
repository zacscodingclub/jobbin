require "test_helper"

class UserCompanyTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email_address: "user@example.com", password: "password123", password_confirmation: "password123")
    @company = Company.create!(
      name: "Acme Corp",
      careers_url: "https://acme.com/careers",
      scraper_type: "greenhouse"
    )
  end

  test "should associate user with company" do
    user_company = UserCompany.create!(user: @user, company: @company)
    assert_equal @user, user_company.user
    assert_equal @company, user_company.company
  end

  test "should require user" do
    user_company = UserCompany.new(company: @company)
    assert_not user_company.valid?
  end

  test "should require company" do
    user_company = UserCompany.new(user: @user)
    assert_not user_company.valid?
  end

  test "should enforce unique user-company pairs" do
    UserCompany.create!(user: @user, company: @company)
    duplicate = UserCompany.new(user: @user, company: @company)
    assert_not duplicate.valid?
  end

  test "user should have many companies" do
    company2 = Company.create!(
      name: "Other Corp",
      careers_url: "https://other.com/careers",
      scraper_type: "lever"
    )

    @user.companies << @company
    @user.companies << company2

    assert_equal 2, @user.companies.count
    assert_includes @user.companies, @company
    assert_includes @user.companies, company2
  end
end
