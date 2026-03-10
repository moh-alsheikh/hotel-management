# hotel-management

> A system for managing hotel operations, bookings, and guests

## Project Configuration

| Setting | Value |
|---|---|
| **Type** | Full-Stack Application, API/Backend Service, Web Application |
| **Team** | Solo developer |
| **Repo** | Single repo |
| **Backend** | Ruby on Rails 8 |
| **Database** | PostgreSQL |
| **CI/CD** | GitHub Actions |
| **Testing** | RSpec + Capybara |
| **Linting** | RuboCop (rails-omakase) |
| **Issue Tracking** | GitHub Issues |
| **Notifications** | None configured |

## Tech Stack

- **Framework:** Ruby on Rails 8.0.2
- **Language:** Ruby
- **Database:** PostgreSQL
- **Frontend:** Hotwire (Turbo + Stimulus), Propshaft, jsbundling-rails, cssbundling-rails
- **Background Jobs:** Solid Queue
- **Caching:** Solid Cache
- **WebSockets:** Solid Cable
- **Deployment:** Kamal + Docker

## Development Setup

```bash
# Install dependencies
bundle install
yarn install

# Database setup
bin/rails db:create db:migrate

# Run development server
bin/dev

# Run tests
bundle exec rspec

# Lint code
bin/rubocop
```

## Agents

| Agent | Role |
|---|---|
| `prime-orchestrator` | Master coordinator for multi-step tasks |
| `solution-architect` | Architecture decisions and design |
| `product-manager` | Requirements and feature planning |
| `devops-engineer` | CI/CD, infrastructure, deployment |
| `qa-engineer` | Testing strategy and quality |

## Conventions

- **Commits:** Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`)
- **Branches:** `feature/<name>`, `fix/<name>`, `chore/<name>`
- **PRs:** All changes via pull request, CI must pass

## Integration Status

| Integration | Status |
|---|---|
| GitHub Actions CI | Configured |
| Brakeman (security) | Configured |
| RuboCop (linting) | Configured |
| Dependabot | Configured |
