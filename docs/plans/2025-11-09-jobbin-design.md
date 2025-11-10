# Jobbin Design Document

**Date:** 2025-11-09
**Status:** Approved

## Overview

Jobbin is a personal job search tool that monitors company career pages directly, bypassing job aggregator platforms to provide earlier access to fresh job postings. Users specify companies and search criteria, and the system scrapes career pages multiple times per day to surface matching opportunities.

**Target Audience:** Initially personal use, with potential to scale to a SaaS if validated.

## Core Value Proposition

- **Earlier access**: Get job postings before they appear on LinkedIn/Indeed
- **Direct from source**: No aggregator bias or delays
- **Personalized monitoring**: Track specific companies and criteria that matter to you
- **Smart filtering**: Structured criteria matching (title, location, remote type, seniority, department)

## Architecture

**Approach:** Modular Monolith - Single Rails 8 application with clear separation between concerns:
- Web layer (authentication, dashboard, preferences)
- Scraping engine (background jobs)
- Matching engine (criteria evaluation)
- Notification service (email digests)

**Why this approach:**
- Rails is built for this pattern
- Simple deployment and maintenance
- Easy to extract services later if needed
- Perfect for personal-to-SaaS evolution

## Technical Stack

- **Framework:** Rails 8
- **Authentication:** Rails 8 built-in authentication generator
- **Database:** PostgreSQL
- **Background Jobs:** Solid Queue (Rails 8 default, PostgreSQL-backed)
- **Frontend:** Hotwire (Turbo + Stimulus), Tailwind CSS
- **Deployment:** DigitalOcean Droplet with Kamal 2
- **Email:** Action Mailer + SMTP (Gmail/SendGrid/Postmark)

## Data Models

### User
- Uses Rails 8 authentication generator
- Fields: email, password_digest, sessions

### Company
- `name` (string)
- `careers_url` (string) - URL to scrape
- `scraper_type` (string) - identifies which scraper class to use
- `scrape_frequency` (integer) - hours between scrapes (default: 6)
- `last_scraped_at` (datetime)
- `active` (boolean)
- `scraper_status` (string) - tracks scraper health

### JobPosting
- `company_id` (foreign key)
- `external_id` (string) - job ID from company system (for deduplication)
- `title` (string)
- `location` (string)
- `remote_type` (enum: remote, hybrid, onsite, unspecified)
- `seniority` (enum: entry, mid, senior, staff, principal, unspecified)
- `department` (string)
- `url` (string) - direct application link
- `description` (text)
- `posted_at` (datetime) - when job appeared on company site
- `first_seen_at` (datetime) - when we first scraped it
- `last_seen_at` (datetime) - most recent scrape where it existed
- `disappeared_at` (datetime) - when we noticed it was gone

### UserCompany (join table)
- `user_id` (foreign key)
- `company_id` (foreign key)
- Links users to companies they monitor

### JobCriteria
- `user_id` (foreign key)
- `name` (string) - e.g., "Senior Engineering Roles"
- `title_keywords` (text array) - keywords to match in job title
- `locations` (text array) - acceptable locations
- `remote_types` (text array) - acceptable remote types
- `seniority_levels` (text array) - acceptable seniority levels
- `departments` (text array) - acceptable departments
- `active` (boolean)

### JobMatch
- `user_id` (foreign key)
- `job_posting_id` (foreign key)
- `job_criteria_id` (foreign key) - which criteria matched it
- `matched_at` (datetime)
- `seen` (boolean, default: false)
- `hidden` (boolean, default: false)
- `notified_at` (datetime)

## Scraping Architecture

### Scraper Organization

**Location:** `app/scrapers/`

**Base Class:** `BaseScraper`
- Defines interface: `scrape` method returns array of job hashes
- Common functionality: HTTP requests, error handling, normalization

**Specific Implementations:**
- `Scrapers::Greenhouse` - for Greenhouse ATS
- `Scrapers::Lever` - for Lever ATS
- `Scrapers::Workday` - for Workday ATS
- `Scrapers::CustomCompanyName` - for custom career pages

Each scraper:
1. Fetches the career page (HTTP or headless browser if needed)
2. Parses HTML/JSON to extract job listings
3. Normalizes data into standard format
4. Returns array with `external_id` for deduplication

### Background Job Flow

**ScheduleScrapesJob** (runs every hour):
- Finds active companies needing scraping based on `last_scraped_at` + `scrape_frequency`
- Enqueues `ScrapeCompanyJob` for each

**ScrapeCompanyJob** (per company):
- Instantiates appropriate scraper
- Runs scrape operation
- Updates/creates JobPosting records
- Updates company's `last_scraped_at`
- Triggers `MatchJobsJob`

**MatchJobsJob** (after scraping):
- Runs matching logic for new JobPostings against active JobCriteria
- Creates JobMatch records
- Triggers `SendMatchNotificationsJob` if matches found

### Error Handling

- Failed scrapes retry with exponential backoff (Solid Queue default, 3 attempts)
- After final failure, email notification sent
- Detailed error logging (HTML snapshot, stack trace)
- `scraper_status` field tracks company health

### Rate Limiting

- 1-2 second delays between requests
- Custom user agent identifying the scraper
- Respect robots.txt
- Manual intervention needed if blocked

## Matching Engine

### Matching Logic

For each new JobPosting, `MatchJobsJob`:
1. Finds all active JobCriteria
2. Checks if job matches ALL specified filters:
   - **title_keywords**: Job title contains ANY keyword (case-insensitive)
   - **locations**: Job location matches ANY location (partial match)
   - **remote_types**: Job's remote_type is in allowed array
   - **seniority_levels**: Job's seniority is in allowed array
   - **departments**: Job's department matches ANY department
   - **Empty filters = match all**
3. Creates JobMatch record if match found

### Optimization

- Simple iteration for personal use (handles hundreds of jobs)
- Add database indices if scaling up
- Consider ElasticSearch for larger scale

## Web Dashboard & UI

### Core Pages

**Dashboard (homepage after login):**
- Shows new matches (`seen = false`)
- Grouped by company or criteria
- Job details: company, title, location, remote type, seniority, apply link
- Actions: Mark as seen, Hide, View details
- Summary stats: new matches today, total active jobs

**Companies Management:**
- List watched companies
- Add company: name, careers URL, scraper type
- Edit/disable/delete companies
- Show scrape status and schedule

**Search Criteria Management:**
- List saved criteria with active/inactive toggle
- Create/edit criteria with multi-select filters
- Show match count per criteria

**Job Archive:**
- Browse all matched jobs
- Filter by company, criteria, date range
- Search within titles/descriptions

## Email Notifications

### Strategy

**Daily Digest Email:**
- Sent once per day at preferred time (e.g., 8am)
- Subject: "Jobbin: X new job matches for [date]"
- Groups matches by company
- Job details: title, location, remote type, seniority, apply link
- Footer links: View all, Manage criteria, Manage companies

**Implementation:**
- `SendDailyDigestJob` runs daily via scheduled job
- Finds unnotified JobMatch records from last 24 hours
- Groups by user and sends email
- Marks matches with `notified_at` timestamp

**Email Service:**
- Action Mailer + SMTP (Gmail, SendGrid free tier, Postmark)
- Configuration in Rails credentials

## Deployment & Infrastructure

### Hosting

**DigitalOcean Droplet:**
- Full control over environment
- ~$12-25/month
- Manual setup: Ruby, Rails, PostgreSQL
- Kamal 2 for zero-downtime deploys
- Let's Encrypt for SSL

### Database

**PostgreSQL:**
- Rails default
- Handles array fields for filters
- Solid Queue uses same database

### Monitoring (Minimal MVP)

- Rails logs for debugging
- Exception notifications via email (exception_notification gem)
- Add proper monitoring (Sentry, Honeybadger) if scaling

## Testing Strategy

**Unit Tests:**
- Matching logic (job matches given criteria)
- Data normalization

**Integration Tests:**
- Scraper parsing with saved HTML fixtures
- Use VCR gem to record HTTP responses

**System Tests:**
- Skip for MVP
- Add if scaling up

## Phased Development

### Phase 1 (MVP - Personal Use)
- User can add companies with URLs and scraper type
- Custom scrapers for 3-5 initial companies
- Basic structured criteria matching
- Dashboard showing new matches
- Daily email digest
- Manual company addition

### Phase 2 (Future - If Validated)
- Curated company list (select from pre-configured companies)
- More scraper implementations
- User can request new companies via platform
- Improved matching intelligence
- Application state tracking (applied, interviewing, etc.)

### Phase 3 (Later Goals)
- Company recommendations (similar companies)
- Add companies without knowing career URL
- Slack/Discord notifications
- Browser extension for application tracking
- Salary data aggregation

## Data Quality Considerations

- Jobs may have missing/messy data
- Normalize where possible, use "unspecified" for missing values
- Matching logic handles enum defaults gracefully
- Store everything for historical analysis

## Future Enhancements (Don't Build Now)

- AI-powered job description analysis
- Multi-user support with proper isolation
- API for third-party integrations
- Mobile app
- Advanced analytics (hiring patterns, repost detection)
- Chrome extension for one-click actions
