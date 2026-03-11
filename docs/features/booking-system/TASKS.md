# Booking System — TASKS.md

## Sprint Goal

Deliver a complete, production-ready booking system on top of the existing
`Booking` model and `BookingsController` foundation. By the end of this sprint,
hotel staff can search availability visually, create bookings through a guided
flow, manage and transition bookings through every lifecycle state, and receive
automated confirmation emails — all backed by comprehensive test coverage.

---

## Sprint Summary

**Status: ✅ COMPLETE — 2026-03-11**

All 28 tasks completed. 358 RSpec examples, 0 failures.

| Track | Tasks | Result |
|-------|-------|--------|
| Architecture | TASK-001, 002, 003 | ✅ ADR + service object interfaces |
| Backend Models & Migrations | TASK-004 → 012 | ✅ no_show, deposit, policy columns, service objects, controllers |
| Views & UI | TASK-013 → 018 | ✅ Availability calendar, booking flow, index filters, guest history |
| Jobs & Mailers | TASK-019, 020 | ✅ Confirmation + cancellation emails via Solid Queue |
| Testing | TASK-021 → 028 | ✅ Model, service, request, policy, mailer, job, system specs |

**Notable fixes applied during implementation:**
- `cancellation_policy` validation scoped to updates only (`status_changed? && persisted?`)
- `Hotel.has_many :guests, through: :bookings` added
- "Book this room" link uses `data: { turbo_frame: "_top" }` for full-page navigation
- Bookings index table links (`View`, guest names, Check In/Out) use `data: { turbo_frame: "_top" }` to prevent frame capture
- Chrome date inputs in system specs use `execute_script` to set values reliably

---

## Post-Sprint: Guest Self-Service & Security Hardening — 2026-03-11

### TASK-029 — Guest availability access [x]
- Opened `AvailabilityPolicy#index?` to `guest` role with documented security guarantees
- Hotel isolation enforced via `current_hotel` → `current_user.hotel`
- Only available rooms exposed (AvailabilityQuery never returns occupied/blocked rooms)
- "Book this room" button hidden for guests via `policy(Booking.new).create?`; replaced with "Contact reception to book this room"

### TASK-030 — Confirmation email delivery in development [x]
- Added `letter_opener` gem (development only)
- Configured `action_mailer.delivery_method = :letter_opener` in `development.rb`
- Emails now open automatically in the browser on booking create/cancel

### TASK-031 — Guest user security hardening [x]
- **GuestsController#index**: Added explicit `authorize Guest` call — guest role raises 403 (the after_action `verify_authorized` skips index actions as a framework convention, but the explicit call is the actual enforcement)
- **GuestPolicy::Scope**: Returns `scope.none` for guest role — double defence: even if authorization somehow passed, no guest records are returned
- **After sign-in redirect**: `after_sign_in_path_for` routes guests to `/availability`, staff to `/`
- **`handle_not_authorized`**: Guest fallback changed from `root_path` (dashboard, staff-only → redirect loop) to `availability_path`
- **Navigation sidebar**: Guests see "Check Availability" only; "Dashboard", "Bookings", "Guests" are staff-only and remain hidden
- **Seed**: Added `guest@hotel.com` / `Password123!` user account (role: guest, hotel: Grand Palace Hotel)

---

## Status Legend

| Symbol | Meaning        |
|--------|----------------|
| [ ]    | Not started    |
| [~]    | In progress    |
| [x]    | Complete       |
| [!]    | Blocked        |

---

## Agent Assignments

| Agent                    | Primary Responsibility                              |
|--------------------------|-----------------------------------------------------|
| `solution-architect`     | Schema design, service objects, architectural ADRs  |
| `rails-developer`        | Models, migrations, controllers, service objects    |
| `frontend-rails-engineer`| Stimulus controllers, Turbo Frames/Streams, views   |
| `notifications-specialist` | Solid Queue jobs, mailers, email templates        |
| `qa-engineer`            | RSpec model/request/system specs, factories         |

---

## Track 1 — Architecture

### TASK-001
- **Title:** Define booking-system architecture and decision record
- **Description:** Document all architectural decisions for the booking system:
  Turbo Frame vs full-page strategy for the availability calendar, service object
  boundaries (`BookingCreator`, `AvailabilityQuery`), Solid Queue job naming, and
  the cancellation policy enforcement point (model vs service). Output a concise
  ADR file so every agent builds to the same contract before writing code.
- **Target files:**
  - `docs/features/booking-system/architecture-decisions.md`
- **Assigned agent:** `solution-architect`
- **Status:** [x]
- **Depends on:** —

### TASK-002
- **Title:** Design `AvailabilityQuery` service object interface
- **Description:** Specify the public interface for `AvailabilityQuery` — inputs
  (`hotel`, `check_in`, `check_out`, `room_type` optional), output (ActiveRecord
  relation of available rooms), and the query strategy that extends the existing
  `Room.available_for` scope to support room type filtering and the `pending`
  status exclusion once TASK-003 lands. Produce a skeleton file with inline
  documentation so `rails-developer` can implement against a clear contract.
- **Target files:**
  - `app/services/availability_query.rb`
- **Assigned agent:** `solution-architect`
- **Status:** [x]
- **Depends on:** TASK-001

### TASK-003
- **Title:** Design `BookingCreator` service object interface
- **Description:** Specify the public interface for `BookingCreator` — inputs
  (booking params, hotel, acting user), outputs (booking record or error
  messages), and the orchestration sequence: business rule validation
  (min stay, capacity, deposit flag), record persistence, and job enqueue.
  Produce a skeleton file with inline documentation.
- **Target files:**
  - `app/services/booking_creator.rb`
- **Assigned agent:** `solution-architect`
- **Status:** [x]
- **Depends on:** TASK-001

---

## Track 2 — Backend Models and Migrations

### TASK-004
- **Title:** Add `no_show` status and `cancellation_reason` column to Booking
- **Description:** Generate a migration that (1) adds `no_show` to the `status`
  string check constraint (or removes the constraint and re-adds it with the
  expanded list), and (2) adds a nullable `cancellation_reason text` column.
  Update the `Booking` enum definition to include `no_show: 'no_show'`. Update
  the existing `active` scope to keep `no_show` excluded. The `pending` status
  already exists in the enum and schema (`default: 'pending'`) — confirm it is
  wired correctly and add it to the `available_for` scope exclusion list.
- **Target files:**
  - `db/migrate/<timestamp>_add_no_show_and_cancellation_reason_to_bookings.rb`
  - `app/models/booking.rb`
  - `db/schema.rb` (auto-updated)
- **Assigned agent:** `rails-developer`
- **Status:** [x]
- **Depends on:** TASK-001

### TASK-005
- **Title:** Add business rule validations to Booking model
- **Description:** Add the following model-level validations and callbacks to
  `app/models/booking.rb`:
  (1) `validate :minimum_stay` — read `hotel.min_stay_nights` (default 1) and
  reject stays shorter than the configured minimum, error on `check_out`.
  (2) `validate :maximum_guests` — reject `guests_count > room.capacity`, error
  on `guests_count`.
  (3) `validate :cancellation_policy` — on update to `cancelled` status, require
  `cancellation_reason` to be present.
  (4) `before_create :flag_deposit_required` — set a `deposit_required` boolean
  (see TASK-006) when `nights > 7`.
  Keep all private; no changes to existing public interface.
- **Target files:**
  - `app/models/booking.rb`
- **Assigned agent:** `rails-developer`
- **Status:** [x]
- **Depends on:** TASK-004, TASK-006

### TASK-006
- **Title:** Add hotel policy columns and `deposit_required` to Booking
- **Description:** Generate a migration that adds:
  - `bookings.deposit_required boolean default false not null`
  - `bookings.deposit_amount decimal(10,2)` (nullable, set when deposit_required)
  - `hotels.min_stay_nights integer default 1 not null`
  - `hotels.check_in_time string default '14:00' not null`
  - `hotels.check_out_time string default '11:00' not null`
  These columns store the configurable business rules referenced in TASK-005.
  Update `Hotel` model with `validates :min_stay_nights, numericality: { greater_than: 0 }`.
- **Target files:**
  - `db/migrate/<timestamp>_add_policy_columns_to_hotels_and_bookings.rb`
  - `app/models/hotel.rb`
  - `app/models/booking.rb`
  - `db/schema.rb` (auto-updated)
- **Assigned agent:** `rails-developer`
- **Status:** [x]
- **Depends on:** TASK-001

### TASK-007
- **Title:** Implement `AvailabilityQuery` service object
- **Description:** Fill in the skeleton from TASK-002. The service must:
  (1) Accept `hotel:`, `check_in:`, `check_out:`, and optional `room_type:`.
  (2) Return an ActiveRecord relation using the existing `Room.available_for`
  scope extended to exclude rooms with `pending` or `confirmed` overlapping
  bookings (update the scope exclusion list).
  (3) Chain `.where(room_type: room_type)` when `room_type` is provided.
  (4) Expose a `#call` method returning the relation, and a class-level `.call`
  convenience wrapper. Keep it a plain Ruby object — no ApplicationRecord
  inheritance.
- **Target files:**
  - `app/services/availability_query.rb`
  - `app/models/room.rb` (scope update)
- **Assigned agent:** `rails-developer`
- **Status:** [x]
- **Depends on:** TASK-002, TASK-004

### TASK-008
- **Title:** Implement `BookingCreator` service object
- **Description:** Fill in the skeleton from TASK-003. The service must:
  (1) Build a `Booking` in `pending` status (changed from the current hardcoded
  `confirmed` in the controller).
  (2) Run all model validations; return `{ success: false, booking: booking }` on
  failure.
  (3) On success, transition status to `confirmed`, persist, then enqueue
  `BookingConfirmationJob` (TASK-017) via `perform_later`.
  (4) Calculate `deposit_amount` as 50% of `total_price` when `deposit_required`.
  (5) Return `{ success: true, booking: booking }` on success.
  Update `BookingsController#create` to delegate to `BookingCreator.call`.
- **Target files:**
  - `app/services/booking_creator.rb`
  - `app/controllers/bookings_controller.rb`
- **Assigned agent:** `rails-developer`
- **Status:** [x]
- **Depends on:** TASK-003, TASK-005, TASK-006, TASK-007

### TASK-009
- **Title:** Add `no_show` action to BookingsController and update cancel action
- **Description:** (1) Add a `no_show` action that authorizes via Pundit, guards
  against invalid state transitions (`status_confirmed?` only), and sets status
  to `no_show`. (2) Update the existing `cancel` action to accept
  `cancellation_reason` from params and persist it to the booking. Add
  `cancellation_reason` to `booking_params`. Update routes to include the
  `no_show` member route. Update `BookingPolicy` with a `no_show?` method
  (admin and receptionist only).
- **Target files:**
  - `app/controllers/bookings_controller.rb`
  - `app/policies/booking_policy.rb`
  - `config/routes.rb`
- **Assigned agent:** `rails-developer`
- **Status:** [x]
- **Depends on:** TASK-004, TASK-008

### TASK-010
- **Title:** Add scopes and filters to BookingsController#index
- **Description:** Extend the `index` action to support chained ActiveRecord
  scopes driven by query params:
  - `params[:status]` — already wired, verify it handles `no_show` and `pending`
  - `params[:check_in_from]` / `params[:check_in_to]` — date range filter on
    `check_in`
  - `params[:guest_id]` — filter by guest
  - `params[:room_type]` — join to rooms and filter by `room_type`
  Introduce a private `filter_bookings(scope)` method to keep the action clean.
  All filters should compose (chainable), not branch.
- **Target files:**
  - `app/controllers/bookings_controller.rb`
- **Assigned agent:** `rails-developer`
- **Status:** [x]
- **Depends on:** TASK-004

---

## Track 3 — Controllers and Services

### TASK-011
- **Title:** Build AvailabilityController for Turbo-powered search
- **Description:** Create a new `AvailabilityController` (not nested under
  bookings) with a single `index` action. The action accepts `check_in`,
  `check_out`, and optional `room_type` params, calls `AvailabilityQuery.call`,
  and responds to both full-page and Turbo Frame requests. On a Turbo Frame
  request, render only the `_rooms` partial inside a
  `turbo_frame_tag "availability_results"`. Authorize with a new
  `AvailabilityPolicy` (all authenticated users can search). Add the route
  `get '/availability', to: 'availability#index'`.
- **Target files:**
  - `app/controllers/availability_controller.rb`
  - `app/policies/availability_policy.rb`
  - `config/routes.rb`
- **Assigned agent:** `rails-developer`
- **Status:** [x]
- **Depends on:** TASK-007

### TASK-012
- **Title:** Add booking history to GuestsController#show
- **Description:** Update `GuestsController#show` to eager-load the guest's
  bookings with associated room data:
  `@bookings = @guest.bookings.includes(:room).recent.limit(50)`.
  Pass `@bookings` to the view. No new controller action needed — extend
  the existing show action only.
- **Target files:**
  - `app/controllers/guests_controller.rb`
- **Assigned agent:** `rails-developer`
- **Status:** [x]
- **Depends on:** TASK-004

---

## Track 4 — UI and Views

### TASK-013
- **Title:** Build availability search form with Turbo Frame wrapper
- **Description:** Create `app/views/availability/index.html.erb` containing:
  (1) A search form with date pickers for `check_in` / `check_out` and a
  `room_type` select (options from `Room.room_types`). The form must target
  `turbo_frame_tag "availability_results"` so submissions update only the
  results area without a full page reload.
  (2) A `turbo_frame_tag "availability_results"` placeholder that renders the
  `_rooms` partial on load and on subsequent Turbo Frame responses.
  (3) A `_rooms.html.erb` partial that lists available rooms with type, capacity,
  price per night, and an "Book this room" link pre-populated with `check_in`,
  `check_out`, and `room_id` params pointing to `new_hotel_booking_path`.
  Style consistently with existing views.
- **Target files:**
  - `app/views/availability/index.html.erb`
  - `app/views/availability/_rooms.html.erb`
- **Assigned agent:** `frontend-rails-engineer`
- **Status:** [x]
- **Depends on:** TASK-011

### TASK-014
- **Title:** Build Stimulus `availability-calendar` controller
- **Description:** Create a Stimulus controller that renders a month-grid
  availability calendar. Requirements:
  (1) Display current month in a 7-column grid; navigate forward/backward one
  month with prev/next buttons (no full page reload — pure JS state).
  (2) Each date cell fetches availability for that day via a Turbo Frame update
  to `availability_results` when clicked, pre-filling the search form.
  (3) Visually distinguish: fully booked dates (red), partially available (amber),
  fully available (green) — data sourced from a `data-availability-map` JSON
  attribute pre-rendered by the server on page load (avoid per-cell AJAX).
  (4) On date-range selection (click start, click end), auto-submit the search
  form via `this.formTarget.requestSubmit()`.
  Keep the controller under 150 lines; extract pure utility functions to a
  separate `availability_calendar_utils.js` if needed.
- **Target files:**
  - `app/javascript/controllers/availability_calendar_controller.js`
  - `app/javascript/controllers/availability_calendar_utils.js` (if needed)
- **Assigned agent:** `frontend-rails-engineer`
- **Status:** [x]
- **Depends on:** TASK-013

### TASK-015
- **Title:** Update booking new/form views for guided creation flow
- **Description:** Refactor `app/views/bookings/new.html.erb` and
  `app/views/bookings/_form.html.erb` to support the guided flow:
  (1) If `room_id`, `check_in`, `check_out` are pre-populated from params
  (arriving from the availability results), display a "Selected Room" summary
  card (room number, type, capacity, price, calculated total) above the form.
  (2) Guest section: a Stimulus-powered `guest-lookup` controller that lets staff
  search existing guests by name/email (Turbo Frame call to guests search
  endpoint), and fall back to inline new-guest fields if no match is found.
  (3) Special requests textarea.
  (4) Deposit notice: if `nights > 7`, display a highlighted banner stating
  "50% deposit required — [calculated amount]".
  (5) Confirmation button with Turbo submission disable-with behavior.
- **Target files:**
  - `app/views/bookings/new.html.erb`
  - `app/views/bookings/_form.html.erb`
  - `app/javascript/controllers/guest_lookup_controller.js`
- **Assigned agent:** `frontend-rails-engineer`
- **Status:** [x]
- **Depends on:** TASK-008, TASK-013

### TASK-016
- **Title:** Build booking confirmation page and update show view
- **Description:** (1) Update `app/views/bookings/show.html.erb` to display all
  booking details: room info, dates, nights count, guests count, total price,
  deposit amount (if applicable), special requests, and status badge.
  (2) Add a "Booking Confirmed" success banner (conditionally shown via
  `flash[:notice]` after creation).
  (3) Add contextual action buttons based on status:
  - `pending` / `confirmed` — "Check In" button (links to `check_in_path`)
  - `checked_in` — "Check Out" button
  - `confirmed` / `pending` — "Cancel Booking" button (opens inline cancel form
    with `cancellation_reason` textarea via Turbo Frame)
  - `confirmed` / `pending` — "Mark No-Show" button (admin/receptionist only)
  (4) Add check-in time / check-out time policy note from hotel settings.
- **Target files:**
  - `app/views/bookings/show.html.erb`
  - `app/views/bookings/_cancel_form.html.erb`
- **Assigned agent:** `frontend-rails-engineer`
- **Status:** [x]
- **Depends on:** TASK-009, TASK-015

### TASK-017-UI
- **Title:** Build enhanced booking index view with filter bar
- **Description:** Redesign `app/views/bookings/index.html.erb` to include:
  (1) A filter bar at the top with status select, date-range inputs for
  `check_in_from` / `check_in_to`, room type select, and a guest name search
  field — all submitted via Turbo Frame `bookings_list` to update only the table.
  (2) The bookings table showing: booking ID, guest name (linked to guest show),
  room number and type, check-in/out dates, nights, status badge (color-coded),
  total price, and action links (View, Check In/Out based on status).
  (3) An empty-state message when no bookings match the filters.
  (4) Preserve existing `recent` ordering and status filter param compatibility.
- **Target files:**
  - `app/views/bookings/index.html.erb`
  - `app/views/bookings/_booking_row.html.erb`
- **Assigned agent:** `frontend-rails-engineer`
- **Status:** [x]
- **Depends on:** TASK-010

### TASK-018
- **Title:** Add booking history section to guest show page
- **Description:** Update `app/views/guests/show.html.erb` to append a
  "Booking History" section below existing guest details. The section should
  render a compact table of the guest's past and upcoming bookings (from
  `@bookings`): dates, room, status badge, total price, and a "View" link.
  Show a "No bookings yet" empty state when `@bookings` is empty. Cap display
  at 50 records (already limited in TASK-012).
- **Target files:**
  - `app/views/guests/show.html.erb`
  - `app/views/guests/_booking_history.html.erb`
- **Assigned agent:** `frontend-rails-engineer`
- **Status:** [x]
- **Depends on:** TASK-012

---

## Track 5 — Background Jobs and Notifications

### TASK-019
- **Title:** Build `BookingConfirmationJob` with mailer
- **Description:** (1) Generate `BookingConfirmationJob < ApplicationJob` with
  `queue_as :default`. The job receives a `booking_id`, reloads the booking with
  `includes(:guest, :room, :hotel)`, and calls
  `BookingMailer.confirmation(booking).deliver_now`.
  (2) Generate `BookingMailer < ApplicationMailer` with a `confirmation(booking)`
  action that sets subject, `to: booking.guest.email`, and renders both HTML and
  text templates.
  (3) HTML template: booking summary card (hotel name, room, dates, nights, total,
  check-in time, special requests, deposit note if applicable), branded with
  hotel name. Text template: plain-text equivalent.
  (4) The job is enqueued by `BookingCreator` (TASK-008) — no direct controller
  enqueue.
- **Target files:**
  - `app/jobs/booking_confirmation_job.rb`
  - `app/mailers/booking_mailer.rb`
  - `app/views/booking_mailer/confirmation.html.erb`
  - `app/views/booking_mailer/confirmation.text.erb`
- **Assigned agent:** `notifications-specialist`
- **Status:** [x]
- **Depends on:** TASK-008

### TASK-020
- **Title:** Build `BookingCancellationJob` with mailer
- **Description:** (1) Generate `BookingCancellationJob < ApplicationJob` with
  `queue_as :default`. The job receives a `booking_id`, reloads the booking, and
  calls `BookingMailer.cancellation(booking).deliver_now`.
  (2) Add `cancellation(booking)` action to `BookingMailer`. Subject:
  "Your booking has been cancelled". Include booking reference, original dates,
  cancellation reason (if present), and refund policy note.
  (3) Enqueue the job from `BookingsController#cancel` after a successful status
  update — use `BookingCancellationJob.perform_later(@booking.id)`.
- **Target files:**
  - `app/jobs/booking_cancellation_job.rb`
  - `app/mailers/booking_mailer.rb`
  - `app/views/booking_mailer/cancellation.html.erb`
  - `app/views/booking_mailer/cancellation.text.erb`
- **Assigned agent:** `notifications-specialist`
- **Status:** [x]
- **Depends on:** TASK-009, TASK-019

---

## Track 6 — Testing

### TASK-021
- **Title:** Model specs for Booking business rules and new statuses
- **Description:** Write RSpec model specs covering all additions from TASKS
  004–006:
  - `no_show` status transitions (valid from `confirmed`, invalid from
    `checked_in` or `checked_out`)
  - `cancellation_reason` required when cancelling (presence validation)
  - `minimum_stay` validation rejects stays below `hotel.min_stay_nights`
  - `maximum_guests` validation rejects `guests_count > room.capacity`
  - `deposit_required` flag set for stays > 7 nights
  - `deposit_amount` equals 50% of `total_price` when deposit required
  Use FactoryBot; extend the `:booking` factory with `no_show` and
  `pending` traits.
- **Target files:**
  - `spec/models/booking_spec.rb`
  - `spec/factories/bookings.rb`
- **Assigned agent:** `qa-engineer`
- **Status:** [x]
- **Depends on:** TASK-004, TASK-005, TASK-006

### TASK-022
- **Title:** Unit specs for `AvailabilityQuery` and `BookingCreator` services
- **Description:** Write RSpec unit specs for both service objects:
  `AvailabilityQuery`:
  - Returns all available rooms when no conflicts exist
  - Excludes rooms with overlapping `pending`, `confirmed`, or `checked_in`
    bookings
  - Filters by `room_type` when provided
  - Returns empty relation when all rooms are booked
  `BookingCreator`:
  - Returns `{ success: true }` and enqueues `BookingConfirmationJob` on valid
    params
  - Returns `{ success: false }` with errors on invalid params (overlap, capacity
    exceeded, min stay violation)
  - Sets `deposit_required` and `deposit_amount` for stays > 7 nights
  Use `have_enqueued_job` matcher; stub external dependencies.
- **Target files:**
  - `spec/services/availability_query_spec.rb`
  - `spec/services/booking_creator_spec.rb`
- **Assigned agent:** `qa-engineer`
- **Status:** [x]
- **Depends on:** TASK-007, TASK-008

### TASK-023
- **Title:** Request specs for AvailabilityController and BookingsController
- **Description:** Write RSpec request specs covering:
  `AvailabilityController`:
  - `GET /availability` renders availability index for authenticated users
  - Turbo Frame request returns only the `_rooms` partial (check
    `response.body` for `turbo-frame` tag)
  - Returns no rooms for fully booked dates
  - Filters by `room_type` param correctly
  `BookingsController` new actions:
  - `PATCH /hotels/:hotel_id/bookings/:id/cancel` with `cancellation_reason`
    updates status and reason, enqueues cancellation job
  - `PATCH /hotels/:hotel_id/bookings/:id/no_show` transitions confirmed booking
    to no_show
  - `GET /hotels/:hotel_id/bookings` with all filter params returns correctly
    filtered results
  Use Devise test helpers for authentication.
- **Target files:**
  - `spec/requests/availability_spec.rb`
  - `spec/requests/bookings_spec.rb`
- **Assigned agent:** `qa-engineer`
- **Status:** [x]
- **Depends on:** TASK-009, TASK-010, TASK-011

### TASK-024
- **Title:** Mailer specs for BookingMailer
- **Description:** Write RSpec mailer specs for both mailer actions:
  `BookingMailer#confirmation`:
  - Sent to `booking.guest.email`
  - Subject includes "confirmed" or "Booking Confirmation"
  - Body includes room number, check-in date, check-out date, total price
  - Body includes deposit amount when `deposit_required` is true
  `BookingMailer#cancellation`:
  - Sent to `booking.guest.email`
  - Subject includes "cancelled"
  - Body includes cancellation reason when present
  - Body includes original booking dates
  Also write job specs asserting that `BookingConfirmationJob` and
  `BookingCancellationJob` call the correct mailer actions.
- **Target files:**
  - `spec/mailers/booking_mailer_spec.rb`
  - `spec/jobs/booking_confirmation_job_spec.rb`
  - `spec/jobs/booking_cancellation_job_spec.rb`
- **Assigned agent:** `qa-engineer`
- **Status:** [x]
- **Depends on:** TASK-019, TASK-020

### TASK-025
- **Title:** System specs for availability calendar and booking creation flow
- **Description:** Write Capybara system specs (JavaScript enabled, Selenium
  driver) covering the end-to-end happy path and key error paths:
  Happy path:
  1. Visit `/availability`, select dates and room type, verify Turbo Frame
     updates room list without full page reload
  2. Click "Book this room", verify new booking form pre-populates dates and
     room summary card
  3. Search for an existing guest by email in the guest lookup field
  4. Submit booking, verify redirect to booking show with confirmation flash
  5. Verify `BookingConfirmationJob` was enqueued (use `have_enqueued_job`)
  Error paths:
  - Selecting dates violating `min_stay_nights` shows validation error inline
  - Selecting guests_count exceeding room capacity shows error on submission
  - Booking an already-occupied room shows availability error
- **Target files:**
  - `spec/system/availability_spec.rb`
  - `spec/system/booking_creation_spec.rb`
- **Assigned agent:** `qa-engineer`
- **Status:** [x]
- **Depends on:** TASK-013, TASK-014, TASK-015, TASK-016

### TASK-026
- **Title:** System specs for booking management actions
- **Description:** Write Capybara system specs covering the booking management
  lifecycle on the booking show and index pages:
  - Check in: click "Check In", verify status badge changes to "Checked In",
    verify room status updates to "Occupied"
  - Check out: from checked_in state, click "Check Out", verify status badge
    and room moves to "Cleaning"
  - Cancel with reason: click "Cancel Booking", fill in cancellation reason
    in inline Turbo Frame form, submit, verify status badge and reason displayed
  - No-show: from confirmed state, click "Mark No-Show", verify status updates
  - Booking index filters: apply date range and status filters, verify table
    updates via Turbo Frame without full page reload
  - Guest booking history: visit guest show page, verify bookings table renders
    correctly
- **Target files:**
  - `spec/system/booking_management_spec.rb`
- **Assigned agent:** `qa-engineer`
- **Status:** [x]
- **Depends on:** TASK-016, TASK-017-UI, TASK-018

### TASK-027
- **Title:** Policy specs for new booking actions
- **Description:** Write Pundit policy specs using `pundit-matchers` for all new
  and updated policy methods:
  - `BookingPolicy#no_show?` — permitted for admin and receptionist; denied for
    guest role
  - `BookingPolicy#cancel?` — verify existing behavior still holds
  - `AvailabilityPolicy#index?` — permitted for all authenticated roles
  Ensure `BookingPolicy::Scope` resolves correctly when `no_show` bookings exist
  (admin sees all, receptionist sees hotel-scoped, guest sees own only).
- **Target files:**
  - `spec/policies/booking_policy_spec.rb`
  - `spec/policies/availability_policy_spec.rb`
- **Assigned agent:** `qa-engineer`
- **Status:** [x]
- **Depends on:** TASK-009, TASK-011

### TASK-028
- **Title:** Update FactoryBot factories for new columns and traits
- **Description:** Update and extend factories to support all new columns and
  scenarios introduced across this feature:
  - `:booking` factory: add `cancellation_reason`, `deposit_required`,
    `deposit_amount` fields with sensible defaults (nil/false/nil)
  - Add traits: `:pending`, `:no_show`, `:with_cancellation_reason`,
    `:deposit_required`, `:long_stay` (9 nights to trigger deposit logic)
  - `:hotel` factory: add `min_stay_nights`, `check_in_time`, `check_out_time`
    with policy defaults
  - `:room` factory: ensure `capacity` is set realistically per `room_type`
    (single: 1, double: 2, suite: 4, deluxe: 3)
  These factories are prerequisite for all spec tasks; complete before TASK-021.
- **Target files:**
  - `spec/factories/bookings.rb`
  - `spec/factories/hotels.rb`
  - `spec/factories/rooms.rb`
- **Assigned agent:** `qa-engineer`
- **Status:** [x]
- **Depends on:** TASK-004, TASK-006

---

## Dependency Map

```
TASK-001 (ADR)
  ├── TASK-002 (AvailabilityQuery interface)
  │     └── TASK-007 (AvailabilityQuery impl)
  │           └── TASK-011 (AvailabilityController)
  │                 └── TASK-013 (Availability views)
  │                       ├── TASK-014 (Calendar Stimulus)
  │                       └── TASK-015 (Booking form)
  ├── TASK-003 (BookingCreator interface)
  │     └── TASK-008 (BookingCreator impl)
  │           ├── TASK-015 (Booking form)
  │           └── TASK-019 (Confirmation job/mailer)
  │                 └── TASK-020 (Cancellation job/mailer)
  ├── TASK-006 (Policy columns migration)
  │     └── TASK-005 (Business rule validations)
  └── TASK-004 (no_show + cancellation_reason migration)
        ├── TASK-005
        ├── TASK-009 (no_show action + cancel update)
        │     ├── TASK-016 (Show view + cancel form)
        │     └── TASK-020
        ├── TASK-010 (Index filters)
        │     └── TASK-017-UI (Index view)
        └── TASK-012 (Guest history controller)
              └── TASK-018 (Guest history view)

TASK-028 (Factories) → TASK-021, TASK-022, TASK-024, TASK-025, TASK-026, TASK-027
TASK-021 → (no downstream)
TASK-022 → TASK-023
TASK-023 → TASK-025, TASK-026
TASK-027 → (no downstream)
```

---

## Execution Order (Recommended)

| Wave | Tasks | Notes |
|------|-------|-------|
| 1 | TASK-001, TASK-028 | Unblock all other tracks immediately |
| 2 | TASK-002, TASK-003, TASK-004, TASK-006 | Parallel: architecture + migrations |
| 3 | TASK-005, TASK-007, TASK-012 | Depend on wave 2 |
| 4 | TASK-008, TASK-009, TASK-010, TASK-011 | Services and controllers |
| 5 | TASK-013, TASK-015, TASK-017-UI, TASK-018 | Views (can start in parallel) |
| 6 | TASK-014, TASK-016, TASK-019, TASK-020 | Calendar JS + mailers |
| 7 | TASK-021, TASK-022, TASK-023, TASK-024, TASK-027 | Specs for models/services/policies |
| 8 | TASK-025, TASK-026 | System specs last (need full stack) |

---

## Out of Scope (This Sprint)

- Online/guest-facing booking portal (public URL without authentication)
- Payment processing and actual deposit collection
- SMS notifications
- Multi-hotel availability comparison view
- Recurring bookings or group bookings
- Revenue reporting and occupancy analytics dashboard
