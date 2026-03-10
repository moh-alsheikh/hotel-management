# Tasks: core-hotel-foundation

**Sprint Goal:** Deliver a working hotel management foundation — models, auth, room grid, booking creation, and dashboard.
**Status: COMPLETE ✅**
**Completed: 2026-03-10**

## Status Legend
- [ ] Not started
- [~] In progress
- [x] Complete

---

## Track 1 — Architecture & Schema (solution-architect)

- [x] TASK-001: Design database schema (ERD, columns, indexes) → `docs/features/core-hotel-foundation/SCHEMA.md`
- [x] TASK-002: Define service layer architecture → `docs/features/core-hotel-foundation/SERVICES.md`

## Track 2 — Backend Models & Migrations (rails-developer)

- [x] TASK-003: Hotel model & migration → `app/models/hotel.rb`, `db/migrate/20260310000001_create_hotels.rb`
- [x] TASK-004: Room model & migration (status enum, scopes) → `app/models/room.rb`, `db/migrate/20260310000002_create_rooms.rb`
- [x] TASK-005: Guest model & migration → `app/models/guest.rb`, `db/migrate/20260310000003_create_guests.rb`
- [x] TASK-006: Booking model & migration (overlap validator) → `app/models/booking.rb`, `db/migrate/20260310000004_create_bookings.rb`
- [x] TASK-007: Seed data for development → `db/seeds.rb`

## Track 3 — Authentication & Authorization (auth-specialist)

- [x] TASK-008: Install Devise, configure User model with roles → `app/models/user.rb`, `db/migrate/20260310000005_devise_create_users.rb`, `config/initializers/devise.rb`
- [x] TASK-009: Implement Pundit policies for all resources → `app/policies/`
- [x] TASK-010: Scoped data access (per-hotel, per-role) → `app/controllers/application_controller.rb`, `app/controllers/concerns/hotel_scoped.rb`

## Track 4 — Controllers & Routing (rails-developer)

- [x] TASK-011: Setup routes and namespacing → `config/routes.rb`
- [x] TASK-012: RoomsController (CRUD + status update + grid) → `app/controllers/rooms_controller.rb`
- [x] TASK-013: GuestsController (registration, search) → `app/controllers/guests_controller.rb`
- [x] TASK-014: BookingsController (create, check-in, check-out, cancel) → `app/controllers/bookings_controller.rb`
- [x] TASK-015: DashboardController (stats) → `app/controllers/dashboard_controller.rb`

## Track 5 — UI / Views (frontend-rails-engineer)

- [x] TASK-016: Application layout & navigation (role-based sidebar) → `app/views/layouts/application.html.erb`, `_flash.html.erb`
- [x] TASK-017: Room Grid view (color-coded, real-time via Turbo Streams) → `app/views/rooms/grid.html.erb`, `_room_grid_card.html.erb`, `room_grid_controller.js`
- [x] TASK-018: Booking creation (date/price Stimulus controller) → `booking_form_controller.js`
- [x] TASK-019: Guest registration & live search → `app/views/guests/`
- [x] TASK-020: Booking creation flow → `app/views/bookings/`
- [x] TASK-021: Dashboard (stats cards, arrivals/departures table) → `app/views/dashboard/index.html.erb`

## Track 6 — Testing (qa-engineer)

- [x] TASK-022: Model specs (validations, associations, overlap detection) → `spec/models/`
- [x] TASK-023: Policy specs (all role/action combinations) → `spec/policies/`
- [x] TASK-024: Request specs (controllers) → `spec/requests/`
- [x] TASK-025: System specs (Capybara — room grid, booking flow) → `spec/system/`
- [x] TASK-026: CI verification → `.github/workflows/ci.yml` (configured)
