# Jobbin Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a personal job search monitoring tool that scrapes company career pages and matches jobs against user criteria.

**Architecture:** Rails 8 modular monolith with built-in authentication, PostgreSQL database, Solid Queue for background jobs, Hotwire for frontend interactivity.

**Tech Stack:** Rails 8, PostgreSQL, Solid Queue, Hotwire (Turbo + Stimulus), Tailwind CSS

---

## Task 1: Rails 8 Application Setup

**Files:**
- Create: Rails app structure
- Create: `config/database.yml`
- Create: `.gitignore`
- Create: `README.md`

**Step 1: Install Rails 8**

Verify Rails version:
```bash
rails --version
```
Expected: Rails 8.x.x

If not installed:
```bash
gem install rails
```

**Step 2: Create new Rails application**

```bash
rails new . --database=postgresql --css=tailwind --skip-test
```

Expected: Rails app created with PostgreSQL and Tailwind configured

**Step 3: Update README**

Edit `README.md`:
```markdown
# Jobbin

Personal job search monitoring tool that scrapes company career pages directly.

## Setup

```bash
bundle install
bin/rails db:create db:migrate
bin/dev
```

## Design

See `docs/plans/2025-11-09-jobbin-design.md` for full design document.
```

**Step 4: Create database**

```bash
bin/rails db:create
```

Expected: Created databases jobbin_development and jobbin_test

**Step 5: Verify application starts**

```bash
bin/dev
```

Expected: Server starts on http://localhost:3000

Stop server (Ctrl+C).

**Step 6: Commit**

```bash
git add .
git commit -m "feat: initialize Rails 8 application with PostgreSQL and Tailwind"
```

---

## Task 2: Authentication Setup

**Files:**
- Create: `app/models/user.rb`
- Create: `app/controllers/sessions_controller.rb`
- Create: `app/views/sessions/*`
- Create: `db/migrate/*_create_users.rb`

**Step 1: Generate authentication**

```bash
bin/rails generate authentication
```

Expected: Creates User model, Session model, authentication controllers and views

**Step 2: Review generated migration**

Check `db/migrate/*_create_users.rb`:
```ruby
class CreateUsers < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
      t.string :email, null: false
      t.string :password_digest, null: false

      t.timestamps
    end
    add_index :users, :email, unique: true
  end
end
```

**Step 3: Run migration**

```bash
bin/rails db:migrate
```

Expected: Users table created

**Step 4: Verify in Rails console**

```bash
bin/rails console
```

```ruby
User.create!(email: "test@example.com", password: "password123", password_confirmation: "password123")
User.count
# => 1
exit
```

**Step 5: Commit**

```bash
git add .
git commit -m "feat: add Rails 8 authentication with User model"
```

---

## Task 3: Company Model

**Files:**
- Create: `test/models/company_test.rb`
- Create: `db/migrate/*_create_companies.rb`
- Create: `app/models/company.rb`

**Step 1: Write the failing test**

Create `test/models/company_test.rb`:
```ruby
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
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/models/company_test.rb
```

Expected: FAIL - uninitialized constant Company

**Step 3: Generate migration**

```bash
bin/rails generate migration CreateCompanies name:string careers_url:string scraper_type:string scrape_frequency:integer last_scraped_at:datetime active:boolean scraper_status:string
```

**Step 4: Edit migration to add defaults and validations**

Edit `db/migrate/*_create_companies.rb`:
```ruby
class CreateCompanies < ActiveRecord::Migration[8.0]
  def change
    create_table :companies do |t|
      t.string :name, null: false
      t.string :careers_url, null: false
      t.string :scraper_type, null: false
      t.integer :scrape_frequency, null: false, default: 6
      t.datetime :last_scraped_at
      t.boolean :active, null: false, default: true
      t.string :scraper_status

      t.timestamps
    end

    add_index :companies, :name
    add_index :companies, :active
  end
end
```

**Step 5: Run migration**

```bash
bin/rails db:migrate
```

Expected: companies table created

**Step 6: Create Company model**

Create `app/models/company.rb`:
```ruby
class Company < ApplicationRecord
  validates :name, presence: true
  validates :careers_url, presence: true
  validates :scraper_type, presence: true
  validates :scrape_frequency, presence: true, numericality: { greater_than: 0 }
end
```

**Step 7: Run tests to verify they pass**

```bash
bin/rails test test/models/company_test.rb
```

Expected: All tests PASS

**Step 8: Commit**

```bash
git add .
git commit -m "feat: add Company model with validations"
```

---

## Task 4: JobPosting Model

**Files:**
- Create: `test/models/job_posting_test.rb`
- Create: `db/migrate/*_create_job_postings.rb`
- Create: `app/models/job_posting.rb`

**Step 1: Write the failing test**

Create `test/models/job_posting_test.rb`:
```ruby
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
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/models/job_posting_test.rb
```

Expected: FAIL - uninitialized constant JobPosting

**Step 3: Generate migration**

```bash
bin/rails generate migration CreateJobPostings company:references external_id:string title:string location:string remote_type:string seniority:string department:string url:string description:text posted_at:datetime first_seen_at:datetime last_seen_at:datetime disappeared_at:datetime
```

**Step 4: Edit migration to add constraints**

Edit `db/migrate/*_create_job_postings.rb`:
```ruby
class CreateJobPostings < ActiveRecord::Migration[8.0]
  def change
    create_table :job_postings do |t|
      t.references :company, null: false, foreign_key: true
      t.string :external_id, null: false
      t.string :title, null: false
      t.string :location
      t.string :remote_type, default: "unspecified"
      t.string :seniority, default: "unspecified"
      t.string :department
      t.string :url, null: false
      t.text :description
      t.datetime :posted_at
      t.datetime :first_seen_at
      t.datetime :last_seen_at
      t.datetime :disappeared_at

      t.timestamps
    end

    add_index :job_postings, [:company_id, :external_id], unique: true
    add_index :job_postings, :remote_type
    add_index :job_postings, :seniority
    add_index :job_postings, :first_seen_at
  end
end
```

**Step 5: Run migration**

```bash
bin/rails db:migrate
```

Expected: job_postings table created

**Step 6: Create JobPosting model**

Create `app/models/job_posting.rb`:
```ruby
class JobPosting < ApplicationRecord
  belongs_to :company

  validates :external_id, presence: true, uniqueness: { scope: :company_id }
  validates :title, presence: true
  validates :url, presence: true

  enum remote_type: {
    remote: "remote",
    hybrid: "hybrid",
    onsite: "onsite",
    unspecified: "unspecified"
  }, _default: "unspecified", validate: true

  enum seniority: {
    entry: "entry",
    mid: "mid",
    senior: "senior",
    staff: "staff",
    principal: "principal",
    unspecified: "unspecified"
  }, _default: "unspecified", validate: true
end
```

**Step 7: Update Company model**

Edit `app/models/company.rb` to add association:
```ruby
class Company < ApplicationRecord
  has_many :job_postings, dependent: :destroy

  validates :name, presence: true
  validates :careers_url, presence: true
  validates :scraper_type, presence: true
  validates :scrape_frequency, presence: true, numericality: { greater_than: 0 }
end
```

**Step 8: Run tests to verify they pass**

```bash
bin/rails test test/models/job_posting_test.rb
```

Expected: All tests PASS

**Step 9: Commit**

```bash
git add .
git commit -m "feat: add JobPosting model with enums and validations"
```

---

## Task 5: User-Company Association

**Files:**
- Create: `test/models/user_company_test.rb`
- Create: `db/migrate/*_create_user_companies.rb`
- Create: `app/models/user_company.rb`
- Modify: `app/models/user.rb`
- Modify: `app/models/company.rb`

**Step 1: Write the failing test**

Create `test/models/user_company_test.rb`:
```ruby
require "test_helper"

class UserCompanyTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "user@example.com", password: "password123", password_confirmation: "password123")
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
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/models/user_company_test.rb
```

Expected: FAIL - uninitialized constant UserCompany

**Step 3: Generate migration**

```bash
bin/rails generate migration CreateUserCompanies user:references company:references
```

**Step 4: Edit migration to add unique constraint**

Edit `db/migrate/*_create_user_companies.rb`:
```ruby
class CreateUserCompanies < ActiveRecord::Migration[8.0]
  def change
    create_table :user_companies do |t|
      t.references :user, null: false, foreign_key: true
      t.references :company, null: false, foreign_key: true

      t.timestamps
    end

    add_index :user_companies, [:user_id, :company_id], unique: true
  end
end
```

**Step 5: Run migration**

```bash
bin/rails db:migrate
```

Expected: user_companies table created

**Step 6: Create UserCompany model**

Create `app/models/user_company.rb`:
```ruby
class UserCompany < ApplicationRecord
  belongs_to :user
  belongs_to :company

  validates :user_id, uniqueness: { scope: :company_id }
end
```

**Step 7: Update User model**

Edit `app/models/user.rb` to add association:
```ruby
class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  has_many :user_companies, dependent: :destroy
  has_many :companies, through: :user_companies

  normalizes :email, with: -> { _1.strip.downcase }
end
```

**Step 8: Update Company model**

Edit `app/models/company.rb` to add association:
```ruby
class Company < ApplicationRecord
  has_many :job_postings, dependent: :destroy
  has_many :user_companies, dependent: :destroy
  has_many :users, through: :user_companies

  validates :name, presence: true
  validates :careers_url, presence: true
  validates :scraper_type, presence: true
  validates :scrape_frequency, presence: true, numericality: { greater_than: 0 }
end
```

**Step 9: Run tests to verify they pass**

```bash
bin/rails test test/models/user_company_test.rb
```

Expected: All tests PASS

**Step 10: Commit**

```bash
git add .
git commit -m "feat: add UserCompany join table for user-company associations"
```

---

## Task 6: JobCriteria Model

**Files:**
- Create: `test/models/job_criteria_test.rb`
- Create: `db/migrate/*_create_job_criteria.rb`
- Create: `app/models/job_criteria.rb`
- Modify: `app/models/user.rb`

**Step 1: Write the failing test**

Create `test/models/job_criteria_test.rb`:
```ruby
require "test_helper"

class JobCriteriaTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "user@example.com", password: "password123", password_confirmation: "password123")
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
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/models/job_criteria_test.rb
```

Expected: FAIL - uninitialized constant JobCriteria

**Step 3: Generate migration**

```bash
bin/rails generate migration CreateJobCriteria user:references name:string title_keywords:text remote_types:text seniority_levels:text departments:text locations:text active:boolean
```

**Step 4: Edit migration to use array type**

Edit `db/migrate/*_create_job_criteria.rb`:
```ruby
class CreateJobCriteria < ActiveRecord::Migration[8.0]
  def change
    create_table :job_criteria do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.text :title_keywords, array: true, default: []
      t.text :locations, array: true, default: []
      t.text :remote_types, array: true, default: []
      t.text :seniority_levels, array: true, default: []
      t.text :departments, array: true, default: []
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :job_criteria, :user_id
    add_index :job_criteria, :active
  end
end
```

**Step 5: Run migration**

```bash
bin/rails db:migrate
```

Expected: job_criteria table created

**Step 6: Create JobCriteria model**

Create `app/models/job_criteria.rb`:
```ruby
class JobCriteria < ApplicationRecord
  belongs_to :user

  validates :name, presence: true

  # PostgreSQL array columns
  attribute :title_keywords, :string, array: true, default: []
  attribute :locations, :string, array: true, default: []
  attribute :remote_types, :string, array: true, default: []
  attribute :seniority_levels, :string, array: true, default: []
  attribute :departments, :string, array: true, default: []
end
```

**Step 7: Update User model**

Edit `app/models/user.rb` to add association:
```ruby
class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  has_many :user_companies, dependent: :destroy
  has_many :companies, through: :user_companies
  has_many :job_criteria, dependent: :destroy

  normalizes :email, with: -> { _1.strip.downcase }
end
```

**Step 8: Run tests to verify they pass**

```bash
bin/rails test test/models/job_criteria_test.rb
```

Expected: All tests PASS

**Step 9: Commit**

```bash
git add .
git commit -m "feat: add JobCriteria model with array fields for filters"
```

---

## Task 7: JobMatch Model

**Files:**
- Create: `test/models/job_match_test.rb`
- Create: `db/migrate/*_create_job_matches.rb`
- Create: `app/models/job_match.rb`
- Modify: `app/models/user.rb`
- Modify: `app/models/job_posting.rb`
- Modify: `app/models/job_criteria.rb`

**Step 1: Write the failing test**

Create `test/models/job_match_test.rb`:
```ruby
require "test_helper"

class JobMatchTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "user@example.com", password: "password123", password_confirmation: "password123")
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
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/models/job_match_test.rb
```

Expected: FAIL - uninitialized constant JobMatch

**Step 3: Generate migration**

```bash
bin/rails generate migration CreateJobMatches user:references job_posting:references job_criteria:references matched_at:datetime seen:boolean hidden:boolean notified_at:datetime
```

**Step 4: Edit migration to add defaults and constraints**

Edit `db/migrate/*_create_job_matches.rb`:
```ruby
class CreateJobMatches < ActiveRecord::Migration[8.0]
  def change
    create_table :job_matches do |t|
      t.references :user, null: false, foreign_key: true
      t.references :job_posting, null: false, foreign_key: true
      t.references :job_criteria, null: false, foreign_key: true
      t.datetime :matched_at, null: false
      t.boolean :seen, null: false, default: false
      t.boolean :hidden, null: false, default: false
      t.datetime :notified_at

      t.timestamps
    end

    add_index :job_matches, [:user_id, :job_posting_id, :job_criteria_id],
              unique: true,
              name: "index_job_matches_on_user_posting_criteria"
    add_index :job_matches, [:user_id, :seen]
    add_index :job_matches, [:user_id, :hidden]
    add_index :job_matches, :notified_at
  end
end
```

**Step 5: Run migration**

```bash
bin/rails db:migrate
```

Expected: job_matches table created

**Step 6: Create JobMatch model**

Create `app/models/job_match.rb`:
```ruby
class JobMatch < ApplicationRecord
  belongs_to :user
  belongs_to :job_posting
  belongs_to :job_criteria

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
```

**Step 7: Update related models**

Edit `app/models/user.rb`:
```ruby
class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  has_many :user_companies, dependent: :destroy
  has_many :companies, through: :user_companies
  has_many :job_criteria, dependent: :destroy
  has_many :job_matches, dependent: :destroy

  normalizes :email, with: -> { _1.strip.downcase }
end
```

Edit `app/models/job_posting.rb`:
```ruby
class JobPosting < ApplicationRecord
  belongs_to :company
  has_many :job_matches, dependent: :destroy

  validates :external_id, presence: true, uniqueness: { scope: :company_id }
  validates :title, presence: true
  validates :url, presence: true

  enum remote_type: {
    remote: "remote",
    hybrid: "hybrid",
    onsite: "onsite",
    unspecified: "unspecified"
  }, _default: "unspecified", validate: true

  enum seniority: {
    entry: "entry",
    mid: "mid",
    senior: "senior",
    staff: "staff",
    principal: "principal",
    unspecified: "unspecified"
  }, _default: "unspecified", validate: true
end
```

Edit `app/models/job_criteria.rb`:
```ruby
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
```

**Step 8: Run tests to verify they pass**

```bash
bin/rails test test/models/job_match_test.rb
```

Expected: All tests PASS

**Step 9: Commit**

```bash
git add .
git commit -m "feat: add JobMatch model with associations and scopes"
```

---

## Task 8: Base Scraper Class

**Files:**
- Create: `app/scrapers/base_scraper.rb`
- Create: `test/scrapers/base_scraper_test.rb`

**Step 1: Write the failing test**

Create `test/scrapers/base_scraper_test.rb`:
```ruby
require "test_helper"

class BaseScraperTest < ActiveSupport::TestCase
  class TestScraper < BaseScraper
    def scrape
      [
        {
          external_id: "test-123",
          title: "Test Job",
          url: "https://example.com/jobs/123",
          location: "San Francisco",
          remote_type: "remote",
          seniority: "senior",
          department: "Engineering",
          description: "Test description"
        }
      ]
    end
  end

  def setup
    @company = Company.create!(
      name: "Test Corp",
      careers_url: "https://test.com/careers",
      scraper_type: "test"
    )
    @scraper = TestScraper.new(@company)
  end

  test "should initialize with company" do
    assert_equal @company, @scraper.company
  end

  test "should raise NotImplementedError for scrape method on base class" do
    base_scraper = BaseScraper.new(@company)
    assert_raises(NotImplementedError) { base_scraper.scrape }
  end

  test "should return normalized jobs from subclass" do
    jobs = @scraper.scrape
    assert_equal 1, jobs.length
    assert_equal "test-123", jobs.first[:external_id]
    assert_equal "Test Job", jobs.first[:title]
  end

  test "should validate required fields in job data" do
    assert @scraper.send(:valid_job_data?, {
      external_id: "123",
      title: "Job",
      url: "https://example.com"
    })

    assert_not @scraper.send(:valid_job_data?, {
      title: "Job",
      url: "https://example.com"
    })

    assert_not @scraper.send(:valid_job_data?, {
      external_id: "123",
      url: "https://example.com"
    })

    assert_not @scraper.send(:valid_job_data?, {
      external_id: "123",
      title: "Job"
    })
  end
end
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/scrapers/base_scraper_test.rb
```

Expected: FAIL - cannot load such file -- scrapers/base_scraper

**Step 3: Create BaseScraper class**

Create `app/scrapers/base_scraper.rb`:
```ruby
class BaseScraper
  attr_reader :company

  def initialize(company)
    @company = company
  end

  # Subclasses must implement this method
  # Returns array of job hashes with structure:
  # {
  #   external_id: String (required),
  #   title: String (required),
  #   url: String (required),
  #   location: String (optional),
  #   remote_type: String (optional: "remote", "hybrid", "onsite", "unspecified"),
  #   seniority: String (optional: "entry", "mid", "senior", "staff", "principal", "unspecified"),
  #   department: String (optional),
  #   description: String (optional),
  #   posted_at: DateTime (optional)
  # }
  def scrape
    raise NotImplementedError, "Subclasses must implement scrape method"
  end

  protected

  def valid_job_data?(job)
    job[:external_id].present? &&
    job[:title].present? &&
    job[:url].present?
  end

  def normalize_remote_type(value)
    return "unspecified" if value.blank?

    normalized = value.to_s.downcase.strip
    case normalized
    when /remote/
      "remote"
    when /hybrid/
      "hybrid"
    when /onsite|office|on-site/
      "onsite"
    else
      "unspecified"
    end
  end

  def normalize_seniority(value)
    return "unspecified" if value.blank?

    normalized = value.to_s.downcase.strip
    case normalized
    when /entry|junior|jr/
      "entry"
    when /mid|intermediate/
      "mid"
    when /senior|sr/
      "senior"
    when /staff/
      "staff"
    when /principal|architect/
      "principal"
    else
      "unspecified"
    end
  end
end
```

**Step 4: Update test helper to load scrapers**

Edit `test/test_helper.rb` to add:
```ruby
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

# Load scrapers
Dir[Rails.root.join("app", "scrapers", "**", "*.rb")].each { |f| require f }

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end
```

**Step 5: Run tests to verify they pass**

```bash
bin/rails test test/scrapers/base_scraper_test.rb
```

Expected: All tests PASS

**Step 6: Commit**

```bash
git add .
git commit -m "feat: add BaseScraper with normalization helpers"
```

---

## Task 9: Scraper Factory

**Files:**
- Create: `app/scrapers/scraper_factory.rb`
- Create: `test/scrapers/scraper_factory_test.rb`

**Step 1: Write the failing test**

Create `test/scrapers/scraper_factory_test.rb`:
```ruby
require "test_helper"

class ScraperFactoryTest < ActiveSupport::TestCase
  def setup
    @company = Company.create!(
      name: "Test Corp",
      careers_url: "https://test.com/careers",
      scraper_type: "greenhouse"
    )
  end

  test "should return scraper instance for valid scraper_type" do
    scraper = ScraperFactory.for(@company)
    assert_instance_of Scrapers::Greenhouse, scraper
  end

  test "should raise error for unknown scraper_type" do
    @company.update!(scraper_type: "unknown")
    error = assert_raises(ScraperFactory::UnknownScraperError) do
      ScraperFactory.for(@company)
    end
    assert_match /Unknown scraper type: unknown/, error.message
  end

  test "should list available scrapers" do
    available = ScraperFactory.available_scrapers
    assert_includes available, "greenhouse"
    assert_kind_of Array, available
  end
end
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/scrapers/scraper_factory_test.rb
```

Expected: FAIL - uninitialized constant ScraperFactory

**Step 3: Create ScraperFactory class**

Create `app/scrapers/scraper_factory.rb`:
```ruby
class ScraperFactory
  class UnknownScraperError < StandardError; end

  SCRAPER_MAP = {
    "greenhouse" => "Scrapers::Greenhouse",
    "lever" => "Scrapers::Lever",
    "workday" => "Scrapers::Workday"
  }.freeze

  def self.for(company)
    scraper_class_name = SCRAPER_MAP[company.scraper_type]

    raise UnknownScraperError, "Unknown scraper type: #{company.scraper_type}" unless scraper_class_name

    scraper_class = scraper_class_name.constantize
    scraper_class.new(company)
  end

  def self.available_scrapers
    SCRAPER_MAP.keys
  end
end
```

**Step 4: Create placeholder scraper classes**

Create `app/scrapers/scrapers/greenhouse.rb`:
```ruby
module Scrapers
  class Greenhouse < BaseScraper
    def scrape
      # TODO: Implement Greenhouse scraping
      []
    end
  end
end
```

Create `app/scrapers/scrapers/lever.rb`:
```ruby
module Scrapers
  class Lever < BaseScraper
    def scrape
      # TODO: Implement Lever scraping
      []
    end
  end
end
```

Create `app/scrapers/scrapers/workday.rb`:
```ruby
module Scrapers
  class Workday < BaseScraper
    def scrape
      # TODO: Implement Workday scraping
      []
    end
  end
end
```

**Step 5: Run tests to verify they pass**

```bash
bin/rails test test/scrapers/scraper_factory_test.rb
```

Expected: All tests PASS

**Step 6: Commit**

```bash
git add .
git commit -m "feat: add ScraperFactory with placeholder scraper classes"
```

---

## Task 10: Greenhouse Scraper Implementation

**Files:**
- Modify: `app/scrapers/scrapers/greenhouse.rb`
- Create: `test/scrapers/scrapers/greenhouse_test.rb`
- Create: `test/fixtures/files/greenhouse_sample.json`

**Step 1: Create sample Greenhouse API response**

Create `test/fixtures/files/greenhouse_sample.json`:
```json
{
  "jobs": [
    {
      "id": 123456,
      "title": "Senior Software Engineer",
      "absolute_url": "https://boards.greenhouse.io/company/jobs/123456",
      "location": {
        "name": "San Francisco, CA"
      },
      "departments": [
        {
          "name": "Engineering"
        }
      ],
      "updated_at": "2025-11-01T10:00:00Z",
      "content": "<p>We are looking for a senior software engineer...</p>"
    },
    {
      "id": 123457,
      "title": "Product Manager - Remote",
      "absolute_url": "https://boards.greenhouse.io/company/jobs/123457",
      "location": {
        "name": "Remote"
      },
      "departments": [
        {
          "name": "Product"
        }
      ],
      "updated_at": "2025-11-02T14:00:00Z",
      "content": "<p>Join our product team...</p>"
    }
  ]
}
```

**Step 2: Write the failing test**

Create `test/scrapers/scrapers/greenhouse_test.rb`:
```ruby
require "test_helper"
require "webmock/minitest"

class Scrapers::GreenhouseTest < ActiveSupport::TestCase
  def setup
    @company = Company.create!(
      name: "Test Corp",
      careers_url: "https://boards-api.greenhouse.io/v1/boards/testcorp/jobs",
      scraper_type: "greenhouse"
    )
    @scraper = Scrapers::Greenhouse.new(@company)

    # Load sample response
    sample_json = File.read(Rails.root.join("test/fixtures/files/greenhouse_sample.json"))

    # Stub HTTP request
    stub_request(:get, @company.careers_url)
      .to_return(status: 200, body: sample_json, headers: { "Content-Type" => "application/json" })
  end

  test "should scrape jobs from Greenhouse API" do
    jobs = @scraper.scrape
    assert_equal 2, jobs.length
  end

  test "should extract correct job data" do
    jobs = @scraper.scrape
    job = jobs.first

    assert_equal "123456", job[:external_id]
    assert_equal "Senior Software Engineer", job[:title]
    assert_equal "https://boards.greenhouse.io/company/jobs/123456", job[:url]
    assert_equal "San Francisco, CA", job[:location]
    assert_equal "Engineering", job[:department]
    assert_includes job[:description], "We are looking for"
  end

  test "should detect remote type from location" do
    jobs = @scraper.scrape
    remote_job = jobs.find { |j| j[:title].include?("Remote") }

    assert_equal "remote", remote_job[:remote_type]
  end

  test "should detect seniority from title" do
    jobs = @scraper.scrape
    senior_job = jobs.find { |j| j[:title].include?("Senior") }

    assert_equal "senior", senior_job[:seniority]
  end

  test "should handle API errors gracefully" do
    stub_request(:get, @company.careers_url)
      .to_return(status: 500)

    assert_raises(Scrapers::Greenhouse::ScraperError) do
      @scraper.scrape
    end
  end
end
```

**Step 3: Add webmock gem**

Edit `Gemfile`:
```ruby
group :test do
  gem "webmock"
end
```

Run:
```bash
bundle install
```

**Step 4: Run test to verify it fails**

```bash
bin/rails test test/scrapers/scrapers/greenhouse_test.rb
```

Expected: FAIL - test expectations not met

**Step 5: Implement Greenhouse scraper**

Edit `app/scrapers/scrapers/greenhouse.rb`:
```ruby
require "net/http"
require "json"

module Scrapers
  class Greenhouse < BaseScraper
    class ScraperError < StandardError; end

    def scrape
      response = fetch_jobs
      jobs_data = JSON.parse(response.body)

      jobs_data["jobs"].map do |job_data|
        normalize_job(job_data)
      end.select { |job| valid_job_data?(job) }
    rescue JSON::ParserError => e
      raise ScraperError, "Failed to parse JSON: #{e.message}"
    rescue => e
      raise ScraperError, "Failed to scrape: #{e.message}"
    end

    private

    def fetch_jobs
      uri = URI(company.careers_url)
      response = Net::HTTP.get_response(uri)

      unless response.is_a?(Net::HTTPSuccess)
        raise ScraperError, "HTTP request failed with status #{response.code}"
      end

      response
    end

    def normalize_job(job_data)
      {
        external_id: job_data["id"].to_s,
        title: job_data["title"],
        url: job_data["absolute_url"],
        location: job_data.dig("location", "name"),
        remote_type: normalize_remote_type(job_data.dig("location", "name")),
        seniority: normalize_seniority(job_data["title"]),
        department: job_data.dig("departments", 0, "name"),
        description: strip_html(job_data["content"]),
        posted_at: parse_date(job_data["updated_at"])
      }
    end

    def strip_html(html)
      return nil if html.blank?
      html.gsub(/<[^>]*>/, " ").gsub(/\s+/, " ").strip
    end

    def parse_date(date_string)
      return nil if date_string.blank?
      Time.parse(date_string)
    rescue ArgumentError
      nil
    end
  end
end
```

**Step 6: Run tests to verify they pass**

```bash
bin/rails test test/scrapers/scrapers/greenhouse_test.rb
```

Expected: All tests PASS

**Step 7: Commit**

```bash
git add .
git commit -m "feat: implement Greenhouse scraper with API support"
```

---

## Task 11: Job Matching Service

**Files:**
- Create: `app/services/job_matcher.rb`
- Create: `test/services/job_matcher_test.rb`

**Step 1: Write the failing test**

Create `test/services/job_matcher_test.rb`:
```ruby
require "test_helper"

class JobMatcherTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "user@example.com", password: "password123", password_confirmation: "password123")
    @company = Company.create!(
      name: "Acme Corp",
      careers_url: "https://acme.com/careers",
      scraper_type: "greenhouse"
    )

    @criteria = JobCriteria.create!(
      user: @user,
      name: "Senior Engineering Roles",
      title_keywords: ["engineer", "software"],
      locations: ["San Francisco", "Remote"],
      remote_types: ["remote", "hybrid"],
      seniority_levels: ["senior", "staff"],
      departments: ["Engineering"]
    )
  end

  test "should match job that meets all criteria" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Senior Software Engineer",
      location: "San Francisco",
      remote_type: "hybrid",
      seniority: "senior",
      department: "Engineering",
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)
    matches = matcher.find_matches

    assert_equal 1, matches.count
    assert_equal @criteria, matches.first
  end

  test "should not match job missing required title keyword" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Senior Product Manager",  # No "engineer" or "software"
      location: "San Francisco",
      remote_type: "hybrid",
      seniority: "senior",
      department: "Engineering",
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)
    matches = matcher.find_matches

    assert_equal 0, matches.count
  end

  test "should not match job with wrong location" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Senior Software Engineer",
      location: "New York",  # Not in criteria
      remote_type: "hybrid",
      seniority: "senior",
      department: "Engineering",
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)
    matches = matcher.find_matches

    assert_equal 0, matches.count
  end

  test "should not match job with wrong remote type" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Senior Software Engineer",
      location: "San Francisco",
      remote_type: "onsite",  # Not in criteria (remote, hybrid)
      seniority: "senior",
      department: "Engineering",
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)
    matches = matcher.find_matches

    assert_equal 0, matches.count
  end

  test "should not match job with wrong seniority" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Software Engineer",
      location: "San Francisco",
      remote_type: "hybrid",
      seniority: "mid",  # Not in criteria (senior, staff)
      department: "Engineering",
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)
    matches = matcher.find_matches

    assert_equal 0, matches.count
  end

  test "should not match job with wrong department" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Senior Software Engineer",
      location: "San Francisco",
      remote_type: "hybrid",
      seniority: "senior",
      department: "Product",  # Not in criteria
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)
    matches = matcher.find_matches

    assert_equal 0, matches.count
  end

  test "should match when criteria has empty filters" do
    criteria = JobCriteria.create!(
      user: @user,
      name: "Any Software Role",
      title_keywords: ["software"],
      locations: [],  # Empty = match any
      remote_types: [],  # Empty = match any
      seniority_levels: [],  # Empty = match any
      departments: []  # Empty = match any
    )

    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Software Engineer",
      location: "Tokyo",
      remote_type: "onsite",
      seniority: "entry",
      department: "Product",
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)
    matches = matcher.find_matches

    assert_includes matches, criteria
  end

  test "should match multiple criteria for same job" do
    criteria2 = JobCriteria.create!(
      user: @user,
      name: "Any Engineering",
      title_keywords: ["engineer"],
      departments: ["Engineering"]
    )

    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Senior Software Engineer",
      location: "San Francisco",
      remote_type: "hybrid",
      seniority: "senior",
      department: "Engineering",
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)
    matches = matcher.find_matches

    assert_equal 2, matches.count
    assert_includes matches, @criteria
    assert_includes matches, criteria2
  end

  test "should only return active criteria" do
    @criteria.update!(active: false)

    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Senior Software Engineer",
      location: "San Francisco",
      remote_type: "hybrid",
      seniority: "senior",
      department: "Engineering",
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)
    matches = matcher.find_matches

    assert_equal 0, matches.count
  end

  test "should create job matches for matched criteria" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Senior Software Engineer",
      location: "San Francisco",
      remote_type: "hybrid",
      seniority: "senior",
      department: "Engineering",
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)

    assert_difference "JobMatch.count", 1 do
      matcher.create_matches!
    end

    match = JobMatch.last
    assert_equal @user, match.user
    assert_equal job, match.job_posting
    assert_equal @criteria, match.job_criteria
  end

  test "should not create duplicate job matches" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Senior Software Engineer",
      location: "San Francisco",
      remote_type: "hybrid",
      seniority: "senior",
      department: "Engineering",
      url: "https://acme.com/jobs/123"
    )

    matcher = JobMatcher.new(job)
    matcher.create_matches!

    # Try to create again
    assert_no_difference "JobMatch.count" do
      matcher.create_matches!
    end
  end
end
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/services/job_matcher_test.rb
```

Expected: FAIL - uninitialized constant JobMatcher

**Step 3: Create JobMatcher service**

Create `app/services/job_matcher.rb`:
```ruby
class JobMatcher
  attr_reader :job_posting

  def initialize(job_posting)
    @job_posting = job_posting
  end

  def find_matches
    JobCriteria.where(active: true).select do |criteria|
      matches_criteria?(criteria)
    end
  end

  def create_matches!
    find_matches.each do |criteria|
      # Skip if match already exists
      next if JobMatch.exists?(
        user: criteria.user,
        job_posting: job_posting,
        job_criteria: criteria
      )

      JobMatch.create!(
        user: criteria.user,
        job_posting: job_posting,
        job_criteria: criteria
      )
    end
  end

  private

  def matches_criteria?(criteria)
    matches_title_keywords?(criteria) &&
    matches_location?(criteria) &&
    matches_remote_type?(criteria) &&
    matches_seniority?(criteria) &&
    matches_department?(criteria)
  end

  def matches_title_keywords?(criteria)
    return true if criteria.title_keywords.empty?

    title_lower = job_posting.title.downcase
    criteria.title_keywords.any? { |keyword| title_lower.include?(keyword.downcase) }
  end

  def matches_location?(criteria)
    return true if criteria.locations.empty?
    return false if job_posting.location.blank?

    location_lower = job_posting.location.downcase
    criteria.locations.any? { |loc| location_lower.include?(loc.downcase) }
  end

  def matches_remote_type?(criteria)
    return true if criteria.remote_types.empty?

    criteria.remote_types.include?(job_posting.remote_type)
  end

  def matches_seniority?(criteria)
    return true if criteria.seniority_levels.empty?

    criteria.seniority_levels.include?(job_posting.seniority)
  end

  def matches_department?(criteria)
    return true if criteria.departments.empty?
    return false if job_posting.department.blank?

    department_lower = job_posting.department.downcase
    criteria.departments.any? { |dept| department_lower.include?(dept.downcase) }
  end
end
```

**Step 4: Run tests to verify they pass**

```bash
bin/rails test test/services/job_matcher_test.rb
```

Expected: All tests PASS

**Step 5: Commit**

```bash
git add .
git commit -m "feat: add JobMatcher service for criteria matching"
```

---

## Task 12: ScrapeCompanyJob

**Files:**
- Create: `app/jobs/scrape_company_job.rb`
- Create: `test/jobs/scrape_company_job_test.rb`

**Step 1: Write the failing test**

Create `test/jobs/scrape_company_job_test.rb`:
```ruby
require "test_helper"
require "webmock/minitest"

class ScrapeCompanyJobTest < ActiveJob::TestCase
  def setup
    @company = Company.create!(
      name: "Test Corp",
      careers_url: "https://boards-api.greenhouse.io/v1/boards/testcorp/jobs",
      scraper_type: "greenhouse"
    )

    sample_json = File.read(Rails.root.join("test/fixtures/files/greenhouse_sample.json"))
    stub_request(:get, @company.careers_url)
      .to_return(status: 200, body: sample_json, headers: { "Content-Type" => "application/json" })
  end

  test "should create new job postings from scrape" do
    assert_difference "JobPosting.count", 2 do
      ScrapeCompanyJob.perform_now(@company.id)
    end
  end

  test "should update last_scraped_at timestamp" do
    freeze_time do
      ScrapeCompanyJob.perform_now(@company.id)
      @company.reload
      assert_equal Time.current, @company.last_scraped_at
    end
  end

  test "should not create duplicate job postings" do
    ScrapeCompanyJob.perform_now(@company.id)

    assert_no_difference "JobPosting.count" do
      ScrapeCompanyJob.perform_now(@company.id)
    end
  end

  test "should update existing job posting" do
    ScrapeCompanyJob.perform_now(@company.id)

    job = JobPosting.find_by(external_id: "123456")
    original_updated_at = job.updated_at

    travel 1.hour

    ScrapeCompanyJob.perform_now(@company.id)
    job.reload

    assert job.updated_at > original_updated_at
  end

  test "should update first_seen_at only on creation" do
    freeze_time do
      ScrapeCompanyJob.perform_now(@company.id)
      job = JobPosting.find_by(external_id: "123456")
      first_seen = job.first_seen_at

      travel 1.hour
      ScrapeCompanyJob.perform_now(@company.id)
      job.reload

      assert_equal first_seen, job.first_seen_at
    end
  end

  test "should update last_seen_at on each scrape" do
    freeze_time do
      ScrapeCompanyJob.perform_now(@company.id)
      job = JobPosting.find_by(external_id: "123456")
      first_last_seen = job.last_seen_at

      travel 1.hour
      ScrapeCompanyJob.perform_now(@company.id)
      job.reload

      assert job.last_seen_at > first_last_seen
    end
  end

  test "should enqueue MatchJobsJob after scraping" do
    assert_enqueued_with(job: MatchJobsJob) do
      ScrapeCompanyJob.perform_now(@company.id)
    end
  end

  test "should handle scraper errors gracefully" do
    stub_request(:get, @company.careers_url)
      .to_return(status: 500)

    assert_nothing_raised do
      ScrapeCompanyJob.perform_now(@company.id)
    end

    @company.reload
    assert_equal "error", @company.scraper_status
  end

  test "should retry on failure" do
    assert ScrapeCompanyJob.new.retry_on.keys.include?(StandardError)
  end
end
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/jobs/scrape_company_job_test.rb
```

Expected: FAIL - uninitialized constant ScrapeCompanyJob

**Step 3: Create ScrapeCompanyJob**

Create `app/jobs/scrape_company_job.rb`:
```ruby
class ScrapeCompanyJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :exponentially_longer, attempts: 3

  def perform(company_id)
    company = Company.find(company_id)

    begin
      scraper = ScraperFactory.for(company)
      jobs_data = scraper.scrape

      jobs_data.each do |job_data|
        upsert_job_posting(company, job_data)
      end

      company.update!(
        last_scraped_at: Time.current,
        scraper_status: "success"
      )

      # Enqueue matching for new jobs
      MatchJobsJob.perform_later(company_id)

    rescue => e
      company.update!(scraper_status: "error")
      Rails.logger.error("Scraping failed for company #{company.id}: #{e.message}")
      raise e
    end
  end

  private

  def upsert_job_posting(company, job_data)
    job = JobPosting.find_or_initialize_by(
      company: company,
      external_id: job_data[:external_id]
    )

    job.assign_attributes(
      title: job_data[:title],
      url: job_data[:url],
      location: job_data[:location],
      remote_type: job_data[:remote_type] || "unspecified",
      seniority: job_data[:seniority] || "unspecified",
      department: job_data[:department],
      description: job_data[:description],
      posted_at: job_data[:posted_at]
    )

    job.first_seen_at ||= Time.current
    job.last_seen_at = Time.current

    job.save!
  end
end
```

**Step 4: Create placeholder MatchJobsJob**

Create `app/jobs/match_jobs_job.rb`:
```ruby
class MatchJobsJob < ApplicationJob
  queue_as :default

  def perform(company_id)
    # TODO: Implement in next task
  end
end
```

**Step 5: Run tests to verify they pass**

```bash
bin/rails test test/jobs/scrape_company_job_test.rb
```

Expected: All tests PASS

**Step 6: Commit**

```bash
git add .
git commit -m "feat: add ScrapeCompanyJob to scrape and upsert job postings"
```

---

## Task 13: MatchJobsJob

**Files:**
- Modify: `app/jobs/match_jobs_job.rb`
- Create: `test/jobs/match_jobs_job_test.rb`

**Step 1: Write the failing test**

Create `test/jobs/match_jobs_job_test.rb`:
```ruby
require "test_helper"

class MatchJobsJobTest < ActiveJob::TestCase
  def setup
    @user = User.create!(email: "user@example.com", password: "password123", password_confirmation: "password123")
    @company = Company.create!(
      name: "Acme Corp",
      careers_url: "https://acme.com/careers",
      scraper_type: "greenhouse"
    )

    @user.companies << @company

    @criteria = JobCriteria.create!(
      user: @user,
      name: "Engineering Roles",
      title_keywords: ["engineer"],
      departments: ["Engineering"]
    )
  end

  test "should create matches for new jobs" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Software Engineer",
      department: "Engineering",
      url: "https://acme.com/jobs/123",
      first_seen_at: Time.current
    )

    assert_difference "JobMatch.count", 1 do
      MatchJobsJob.perform_now(@company.id)
    end

    match = JobMatch.last
    assert_equal job, match.job_posting
    assert_equal @criteria, match.job_criteria
  end

  test "should only match new jobs from last scrape" do
    old_job = JobPosting.create!(
      company: @company,
      external_id: "job-old",
      title: "Software Engineer",
      department: "Engineering",
      url: "https://acme.com/jobs/old",
      first_seen_at: 2.days.ago
    )

    new_job = JobPosting.create!(
      company: @company,
      external_id: "job-new",
      title: "Software Engineer",
      department: "Engineering",
      url: "https://acme.com/jobs/new",
      first_seen_at: Time.current
    )

    # Should only match the new job
    assert_difference "JobMatch.count", 1 do
      MatchJobsJob.perform_now(@company.id, since: 1.hour.ago)
    end

    assert JobMatch.exists?(job_posting: new_job)
    assert_not JobMatch.exists?(job_posting: old_job)
  end

  test "should not create duplicate matches" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Software Engineer",
      department: "Engineering",
      url: "https://acme.com/jobs/123",
      first_seen_at: Time.current
    )

    MatchJobsJob.perform_now(@company.id)

    assert_no_difference "JobMatch.count" do
      MatchJobsJob.perform_now(@company.id)
    end
  end

  test "should match against multiple users criteria" do
    user2 = User.create!(email: "user2@example.com", password: "password123", password_confirmation: "password123")
    user2.companies << @company

    criteria2 = JobCriteria.create!(
      user: user2,
      name: "All Jobs",
      title_keywords: ["engineer"]
    )

    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Software Engineer",
      department: "Engineering",
      url: "https://acme.com/jobs/123",
      first_seen_at: Time.current
    )

    assert_difference "JobMatch.count", 2 do
      MatchJobsJob.perform_now(@company.id)
    end
  end

  test "should skip jobs that don't match any criteria" do
    job = JobPosting.create!(
      company: @company,
      external_id: "job-123",
      title: "Product Manager",  # Doesn't match "engineer"
      department: "Product",
      url: "https://acme.com/jobs/123",
      first_seen_at: Time.current
    )

    assert_no_difference "JobMatch.count" do
      MatchJobsJob.perform_now(@company.id)
    end
  end
end
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/jobs/match_jobs_job_test.rb
```

Expected: FAIL - test expectations not met

**Step 3: Implement MatchJobsJob**

Edit `app/jobs/match_jobs_job.rb`:
```ruby
class MatchJobsJob < ApplicationJob
  queue_as :default

  def perform(company_id, since: 1.hour.ago)
    company = Company.find(company_id)

    # Find jobs from this company that were first seen since the given time
    new_jobs = company.job_postings.where("first_seen_at >= ?", since)

    new_jobs.each do |job|
      matcher = JobMatcher.new(job)
      matcher.create_matches!
    end
  end
end
```

**Step 4: Update ScrapeCompanyJob to pass timestamp**

Edit `app/jobs/scrape_company_job.rb`:
```ruby
class ScrapeCompanyJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :exponentially_longer, attempts: 3

  def perform(company_id)
    company = Company.find(company_id)
    scrape_started_at = Time.current

    begin
      scraper = ScraperFactory.for(company)
      jobs_data = scraper.scrape

      jobs_data.each do |job_data|
        upsert_job_posting(company, job_data)
      end

      company.update!(
        last_scraped_at: Time.current,
        scraper_status: "success"
      )

      # Match jobs that were first seen during this scrape
      MatchJobsJob.perform_later(company_id, since: scrape_started_at)

    rescue => e
      company.update!(scraper_status: "error")
      Rails.logger.error("Scraping failed for company #{company.id}: #{e.message}")
      raise e
    end
  end

  private

  def upsert_job_posting(company, job_data)
    job = JobPosting.find_or_initialize_by(
      company: company,
      external_id: job_data[:external_id]
    )

    job.assign_attributes(
      title: job_data[:title],
      url: job_data[:url],
      location: job_data[:location],
      remote_type: job_data[:remote_type] || "unspecified",
      seniority: job_data[:seniority] || "unspecified",
      department: job_data[:department],
      description: job_data[:description],
      posted_at: job_data[:posted_at]
    )

    job.first_seen_at ||= Time.current
    job.last_seen_at = Time.current

    job.save!
  end
end
```

**Step 5: Run tests to verify they pass**

```bash
bin/rails test test/jobs/match_jobs_job_test.rb
```

Expected: All tests PASS

**Step 6: Run all job tests**

```bash
bin/rails test test/jobs/
```

Expected: All tests PASS

**Step 7: Commit**

```bash
git add .
git commit -m "feat: add MatchJobsJob to create job matches for new postings"
```

---

## Task 14: Companies Controller & Views

**Files:**
- Create: `app/controllers/companies_controller.rb`
- Create: `test/controllers/companies_controller_test.rb`
- Create: `app/views/companies/index.html.erb`
- Create: `app/views/companies/new.html.erb`
- Create: `app/views/companies/_form.html.erb`
- Modify: `config/routes.rb`

**Step 1: Write the failing test**

Create `test/controllers/companies_controller_test.rb`:
```ruby
require "test_helper"

class CompaniesControllerTest < ActionDispatch::IntegrationTest
  def setup
    @user = User.create!(email: "user@example.com", password: "password123", password_confirmation: "password123")
    post session_url, params: { email: @user.email, password: "password123" }
  end

  test "should get index" do
    get companies_url
    assert_response :success
  end

  test "should show user's companies" do
    company = Company.create!(
      name: "Acme Corp",
      careers_url: "https://acme.com/careers",
      scraper_type: "greenhouse"
    )
    @user.companies << company

    get companies_url
    assert_response :success
    assert_select "h2", text: /Acme Corp/
  end

  test "should get new" do
    get new_company_url
    assert_response :success
  end

  test "should create company and associate with user" do
    assert_difference ["Company.count", "UserCompany.count"], 1 do
      post companies_url, params: {
        company: {
          name: "Test Corp",
          careers_url: "https://test.com/careers",
          scraper_type: "greenhouse"
        }
      }
    end

    assert_redirected_to companies_url
    assert_equal "Test Corp", @user.companies.last.name
  end

  test "should not create invalid company" do
    assert_no_difference "Company.count" do
      post companies_url, params: {
        company: {
          name: "",
          careers_url: "https://test.com/careers",
          scraper_type: "greenhouse"
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "should destroy company association" do
    company = Company.create!(
      name: "Acme Corp",
      careers_url: "https://acme.com/careers",
      scraper_type: "greenhouse"
    )
    @user.companies << company

    assert_difference "UserCompany.count", -1 do
      delete company_url(company)
    end

    assert_redirected_to companies_url
  end
end
```

**Step 2: Run test to verify it fails**

```bash
bin/rails test test/controllers/companies_controller_test.rb
```

Expected: FAIL - No route matches

**Step 3: Add routes**

Edit `config/routes.rb`:
```ruby
Rails.application.routes.draw do
  # Authentication routes (generated by Rails 8 auth)
  resource :session
  resources :passwords, param: :token

  # Application routes
  resources :companies, except: [:show, :edit, :update]

  root "dashboard#index"

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check
end
```

**Step 4: Create CompaniesController**

Create `app/controllers/companies_controller.rb`:
```ruby
class CompaniesController < ApplicationController
  before_action :require_authentication

  def index
    @companies = current_user.companies.order(created_at: :desc)
  end

  def new
    @company = Company.new
    @available_scrapers = ScraperFactory.available_scrapers
  end

  def create
    @company = Company.new(company_params)

    if @company.save
      current_user.companies << @company
      redirect_to companies_url, notice: "Company added successfully."
    else
      @available_scrapers = ScraperFactory.available_scrapers
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    company = Company.find(params[:id])
    user_company = current_user.user_companies.find_by(company: company)

    if user_company
      user_company.destroy
      redirect_to companies_url, notice: "Company removed from your watchlist."
    else
      redirect_to companies_url, alert: "Company not found."
    end
  end

  private

  def company_params
    params.require(:company).permit(:name, :careers_url, :scraper_type, :scrape_frequency)
  end

  def require_authentication
    redirect_to new_session_url unless authenticated?
  end

  def authenticated?
    current_user.present?
  end
end
```

**Step 5: Create index view**

Create `app/views/companies/index.html.erb`:
```erb
<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
  <div class="md:flex md:items-center md:justify-between mb-6">
    <div class="flex-1 min-w-0">
      <h1 class="text-3xl font-bold text-gray-900">Your Companies</h1>
    </div>
    <div class="mt-4 flex md:mt-0 md:ml-4">
      <%= link_to "Add Company", new_company_path, class: "btn btn-primary" %>
    </div>
  </div>

  <% if @companies.any? %>
    <div class="bg-white shadow overflow-hidden sm:rounded-md">
      <ul role="list" class="divide-y divide-gray-200">
        <% @companies.each do |company| %>
          <li>
            <div class="px-4 py-4 sm:px-6">
              <div class="flex items-center justify-between">
                <div class="flex-1">
                  <h2 class="text-xl font-semibold text-gray-900"><%= company.name %></h2>
                  <p class="mt-1 text-sm text-gray-500"><%= company.careers_url %></p>
                  <div class="mt-2 flex items-center text-sm text-gray-500">
                    <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-blue-100 text-blue-800">
                      <%= company.scraper_type %>
                    </span>
                    <span class="ml-3">Scrapes every <%= company.scrape_frequency %> hours</span>
                    <% if company.last_scraped_at %>
                      <span class="ml-3">Last scraped: <%= time_ago_in_words(company.last_scraped_at) %> ago</span>
                    <% end %>
                  </div>
                </div>
                <div>
                  <%= button_to "Remove", company_path(company), method: :delete,
                                data: { confirm: "Are you sure?" },
                                class: "text-red-600 hover:text-red-900" %>
                </div>
              </div>
            </div>
          </li>
        <% end %>
      </ul>
    </div>
  <% else %>
    <div class="text-center py-12">
      <p class="text-gray-500">You haven't added any companies yet.</p>
      <%= link_to "Add your first company", new_company_path, class: "mt-4 btn btn-primary" %>
    </div>
  <% end %>
</div>
```

**Step 6: Create new view**

Create `app/views/companies/new.html.erb`:
```erb
<div class="max-w-2xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
  <h1 class="text-3xl font-bold text-gray-900 mb-6">Add Company</h1>

  <%= render "form", company: @company %>
</div>
```

**Step 7: Create form partial**

Create `app/views/companies/_form.html.erb`:
```erb
<%= form_with(model: company, class: "space-y-6") do |form| %>
  <% if company.errors.any? %>
    <div class="rounded-md bg-red-50 p-4">
      <h3 class="text-sm font-medium text-red-800">
        <%= pluralize(company.errors.count, "error") %> prohibited this company from being saved:
      </h3>
      <ul class="mt-2 text-sm text-red-700 list-disc list-inside">
        <% company.errors.full_messages.each do |message| %>
          <li><%= message %></li>
        <% end %>
      </ul>
    </div>
  <% end %>

  <div>
    <%= form.label :name, class: "block text-sm font-medium text-gray-700" %>
    <%= form.text_field :name, class: "mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500", placeholder: "e.g., Stripe" %>
  </div>

  <div>
    <%= form.label :careers_url, "Careers Page URL", class: "block text-sm font-medium text-gray-700" %>
    <%= form.text_field :careers_url, class: "mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500", placeholder: "https://stripe.com/jobs" %>
    <p class="mt-1 text-sm text-gray-500">The URL to the company's careers page or API endpoint</p>
  </div>

  <div>
    <%= form.label :scraper_type, class: "block text-sm font-medium text-gray-700" %>
    <%= form.select :scraper_type, @available_scrapers.map { |s| [s.titleize, s] }, {}, class: "mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500" %>
    <p class="mt-1 text-sm text-gray-500">Select the ATS platform the company uses</p>
  </div>

  <div>
    <%= form.label :scrape_frequency, "Scrape Frequency (hours)", class: "block text-sm font-medium text-gray-700" %>
    <%= form.number_field :scrape_frequency, value: company.scrape_frequency || 6, min: 1, class: "mt-1 block w-full rounded-md border-gray-300 shadow-sm focus:border-blue-500 focus:ring-blue-500" %>
    <p class="mt-1 text-sm text-gray-500">How often to check for new jobs (default: 6 hours)</p>
  </div>

  <div class="flex justify-end space-x-3">
    <%= link_to "Cancel", companies_path, class: "btn btn-secondary" %>
    <%= form.submit "Add Company", class: "btn btn-primary" %>
  </div>
<% end %>
```

**Step 8: Add helper CSS classes**

Create `app/assets/stylesheets/application.tailwind.css` (if not exists) and add:
```css
@tailwind base;
@tailwind components;
@tailwind utilities;

@layer components {
  .btn {
    @apply inline-flex items-center px-4 py-2 border font-medium rounded-md shadow-sm focus:outline-none focus:ring-2 focus:ring-offset-2;
  }

  .btn-primary {
    @apply btn border-transparent text-white bg-blue-600 hover:bg-blue-700 focus:ring-blue-500;
  }

  .btn-secondary {
    @apply btn border-gray-300 text-gray-700 bg-white hover:bg-gray-50 focus:ring-blue-500;
  }
}
```

**Step 9: Run tests to verify they pass**

```bash
bin/rails test test/controllers/companies_controller_test.rb
```

Expected: All tests PASS

**Step 10: Commit**

```bash
git add .
git commit -m "feat: add Companies controller and views for managing watched companies"
```

---

## Next Steps

This implementation plan continues with:
- Task 15: Job Criteria Controller & Views
- Task 16: Dashboard Controller & Views
- Task 17: Daily Digest Mailer
- Task 18: Schedule Scrapes Job
- Task 19: Deployment Setup
- Task 20: Production Testing

The core foundation is now in place. Would you like me to continue with the remaining tasks?
