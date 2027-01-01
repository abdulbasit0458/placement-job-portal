# Job Portal: Technical Design Document (PK-FS-W1-02)
Author: <ABDUL BASIT>

## 1. Requirement Analysis
Assumption: the briefing does not name the 12 modules, so this list is proposed.
M = Mandatory, S = Stretch.

| # | Module | User story | Scope |
|---|--------|------------|-------|
| 1 | Authentication and roles | As a Candidate or Employer, I can register and log in so that I reach my own features. | M |
| 2 | Candidate profiles | As a Candidate, I can maintain my profile and CV so that employers can assess me. | M |
| 3 | Company profiles | As an Employer, I can manage my company page so that candidates can trust my jobs. | M |
| 4 | Opportunities | As an Employer, I can create, edit and close jobs so that I can hire. | M |
| 5 | Skills | As an Admin, I can manage the skill list so that matching stays consistent. | M |
| 6 | Search and filtering | As a Candidate, I can filter jobs by skill, city and type so that I find relevant work. | M |
| 7 | Applications | As a Candidate, I can apply once to a job so that I am considered. | M |
| 8 | Application tracking | As an Employer, I can change application status so that candidates see progress. | M |
| 9 | Notifications | As a Candidate, I am notified of status changes so that I can respond. | M |
| 10 | Admin moderation | As an Admin, I can verify companies and suspend users so that the portal stays safe. | M |
| 11 | Activity logs | As an Admin, I can review key actions so that I can audit problems. | S |
| 12 | Reports and analytics | As an Admin, I can view hiring statistics so that I can monitor usage. | S |

## 2. Database ERD (3NF)

```mermaid
erDiagram
    users ||--o| candidate_profiles : has
    users ||--o| companies : owns
    companies ||--o{ opportunities : posts
    opportunities ||--o{ opportunity_skill : requires
    skills ||--o{ opportunity_skill : tagged
    candidate_profiles ||--o{ candidate_skill : has
    skills ||--o{ candidate_skill : tagged
    opportunities ||--o{ applications : receives
    candidate_profiles ||--o{ applications : submits
    applications ||--o{ application_status_histories : records
    users ||--o{ application_status_histories : changes
    users ||--o{ notifications : receives
    users |o--o{ activity_logs : performs
```

All tables have primary key `id` except the two pivots. Tables have timestamps unless noted.

| Table | Main columns | Foreign keys | Unique / indexes |
|---|---|---|---|
| users | name, email, password, role, status | none | U(email), I(role, status) |
| candidate_profiles | headline, city, experience_years, cv_path | user_id | U(user_id), I(city, experience_years) |
| companies | name, slug, city, verified_at | user_id | U(user_id), U(slug) |
| opportunities | title, description, city, type, status, published_at, closes_at | company_id | I(status, city, type), I(status, published_at), I(company_id, status), FULLTEXT(title, description) |
| skills | name | none | U(name) |
| opportunity_skill | pivot | opportunity_id, skill_id | PK(opportunity_id, skill_id), I(skill_id, opportunity_id) |
| candidate_skill | pivot | candidate_id, skill_id | PK(candidate_id, skill_id), I(skill_id, candidate_id) |
| applications | cover_letter, status | opportunity_id, candidate_id | **U(opportunity_id, candidate_id)**, I(candidate_id, status), I(opportunity_id, status) |
| application_status_histories | from_status, to_status, note, created_at only | application_id, changed_by (users) | I(application_id, created_at) |
| notifications | UUID id, type, notifiable_type, notifiable_id, data, read_at | polymorphic, no database FK | I(notifiable_type, notifiable_id, read_at) |
| activity_logs | action, subject_type, subject_id, created_at only | user_id (nullable) | I(user_id, created_at), I(subject_type, subject_id) |

`candidate_id` references `candidate_profiles.id`.

### Integrity rules
- The unique key on applications stops duplicate applications, including simultaneous requests.
- Status history is append-only: the application never updates or deletes these rows.
- Applications and their history are not deleted; jobs are closed and users suspended instead.
- `applications.status` stores the current status; history stores each change. Both are written in one transaction.
- The job table is named `opportunities` because Laravel already uses `jobs` for queues.

## 3. System Architecture
This is the planned design.

```mermaid
flowchart LR
    V[Vue 3 pages] -->|Inertia| W[Web routes]
    C[API clients] -->|JSON| A[API routes /api/v1]
    W --> K[Controllers + Form Requests]
    A --> K
    K --> P[Policies]
    K --> S[Service classes]
    S --> D[(MySQL)]
    S --> Q[Queued Jobs]
    Q --> D
```

- Web: middleware authenticates, Form Requests validate, Policies authorize, controllers call services and return an Inertia page.
- API: versioned under `/api/v1`, authenticated with Sanctum, returns JSON resources and reuses the same services and policies.
- Services hold business rules, for example applying to a job and changing status in a transaction.
- Queued Jobs send notifications and write activity logs after the transaction commits.

## 4. RBAC Permission Matrix
"Own" means only records belonging to that user or their company.

| Action | Candidate | Employer | Admin |
|---|---|---|---|
| View published opportunities | Yes | Yes | Yes |
| Edit candidate profile | Own | No | No |
| View candidate profiles | Own | Applicants only | All |
| Edit company | No | Own | All |
| Create opportunity | No | Own | No |
| Edit or close opportunity | No | Own | All |
| Apply to opportunity | Yes | No | No |
| View applications | Own | Own | All |
| Change application status | Withdraw own | Own | No |
| Manage skills | No | No | Yes |
| Verify companies, suspend users | No | No | Yes |
| View activity logs and reports | No | No | Yes |

Public registration allows only Candidate or Employer. Admin accounts are seeded.

## 5. Indexing Strategy
- Candidate search: `candidate_profiles(city, experience_years)` and `candidate_skill(skill_id, candidate_id)`.
- Opportunity filtering: `opportunities(status, city, type)`, `opportunities(status, published_at)` and `opportunity_skill(skill_id, opportunity_id)`.
- Keyword search: FULLTEXT on opportunity title and description.
- Composite indexes are used from the leftmost column; check queries with `EXPLAIN` in Week 2.

## 6. Six-Week Implementation Plan

| Week | Focus | Deliverables |
|---|---|---|
| 1 | Setup and planning | Local project, this design document |
| 2 | Database and queries | Migrations, models, relationships, factories, seeders, search queries checked with EXPLAIN |
| 3 | Frontend dashboards | Candidate, Employer and Admin dashboards in Vue 3, job search and apply screens |
| 4 | Roles and permissions | Policies, role middleware, status workflow, notifications, versioned API |
| 5 | Automated testing | Feature tests for permissions, duplicate applications and status changes |
| 6 | Final release | Bug fixes, performance check, documentation, demo |

Basic role checks are added with each feature and completed in Week 4.

## 7. Risks and Mitigations

| Risk | Mitigation |
|---|---|
| Users access other users' data | Policies on every protected action and tests for denied access |
| Duplicate applications | Database unique key and a friendly error message |
| Slow search as data grows | Indexes, pagination, eager loading and EXPLAIN |
| Failed queued jobs | Retries, failed jobs table and logging |
| Secrets committed to Git | `.env` stays ignored, placeholders only in `.env.example`, review changes before push |
| Scope too large for six weeks |