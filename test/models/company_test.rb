require "test_helper"

class CompanyTest < ActiveSupport::TestCase
  test "should be valid with required attributes" do
    company = Company.new(
      name: "Acme Corp",
      careers_url: "https://acme.com/careers",
      scraper_type: "greenhouse"
    )
    assert company.valid?
  end

  test "should require name" do
    company = Company.new(careers_url: "https://acme.com/careers", scraper_type: "greenhouse")
    assert_not company.valid?
    assert_includes company.errors[:name], "can't be blank"
  end

  test "should require careers_url" do
    company = Company.new(name: "Acme Corp", scraper_type: "greenhouse")
    assert_not company.valid?
    assert_includes company.errors[:careers_url], "can't be blank"
  end

  test "should require scraper_type" do
    company = Company.new(name: "Acme Corp", careers_url: "https://acme.com/careers")
    assert_not company.valid?
    assert_includes company.errors[:scraper_type], "can't be blank"
  end

  test "should default active to true" do
    company = Company.create!(
      name: "Acme Corp",
      careers_url: "https://acme.com/careers",
      scraper_type: "greenhouse"
    )
    assert company.active?
  end

  test "should default scrape_frequency to 6 hours" do
    company = Company.create!(
      name: "Acme Corp",
      careers_url: "https://acme.com/careers",
      scraper_type: "greenhouse"
    )
    assert_equal 6, company.scrape_frequency
  end
end
