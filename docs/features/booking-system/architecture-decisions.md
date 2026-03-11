# Architecture Decision Record — Booking System

**Feature:** booking-system
**Date:** 2026-03-11
**Status:** Accepted
**Author:** Solution Architect

---

## Context

The core hotel foundation established the `Booking`, `Room`, `Guest`, `Hotel`, and `User` models along with a `BookingsController` wired through the `HotelScoped` concern. The existing controller handles the full CRUD lifecycle and the three primary status transitions (check_in, check_out, cancel) directly via inline logic.

This sprint builds on that foundation to deliver: a Turbo-powered availability search, structured service objects for query and creation logic, a complete status workflow (including no-show handling), model-level cancellation policy enforcement, deposit calculation, and async notifications via Solid Queue.

All six decisions below govern how the new code is layered onto the existing foundation. Agents must not deviate from these interfaces — they are the contract that lets all tracks build in parallel.

---

## Decision 1 — Turbo Frame Strategy for Availability Search

### Context

The existing `BookingsController#new` action already loads available rooms inline by calling `Room.available_for` with date params. A receptionist needs an interactive search experience — change dates, optionally filter by room type, see results update without a full page reload — before initiating a booking. Two approaches were considered:

- **Option A:** Add an `availability` action directly to `BookingsController` and use a Turbo Frame scoped to that action.
- **Option B:** Create a dedicated `AvailabilityController` at `GET /availability` with its own Turbo Frame response path.

### Decision

**Option B.** Create `AvailabilityController` with a single `index` action at `GET /availability`. All search requests target this endpoint. Turbo Frame responses render only the `_rooms` partial inside a named frame:

```erb
turbo_frame_tag "availability_results"
```

The search form sets `data-turbo-frame="availability_results"` so submissions replace only the results region. Full-page requests (direct URL load) receive the complete layout. The controller authorizes via a dedicated `AvailabilityPolicy` that permits any authenticated user.

### Rationale

`BookingsController` already has eight actions. Adding availability search there couples two separate concerns — resource management and search — into one controller that would then need to respond differently depending on whether a Turbo Frame header is present. A dedicated controller has one job, one policy, and one route. It also means the Stimulus `availability-calendar` controller (TASK-014) has a clean, stable endpoint to target independently of booking CRUD. Receptionists frequently search availability without immediately creating a booking; the dedicated route supports bookmarking and direct access.

Extending `BookingsController#new` to handle the search-then-book flow would also complicate the `new` action's existing param-pre-population logic (`params[:check_in]`, `params[:check_out]`, `params[:room_id]`) which is deliberately kept simple.

### Consequences

- A new route `get '/availability', to: 'availability#index'` must be added to `config/routes.rb`.
- `AvailabilityController` must include `HotelScoped` so that all room queries are scoped to `current_hotel`.
- `AvailabilityPolicy` is a trivial policy: any authenticated staff role (admin, receptionist, housekeeping) can call `index?`. The guest role cannot.
- The "Book this room" link in the `_rooms` partial points to `new_booking_path` with `check_in`, `check_out`, and `room_id` as query params, preserving the existing pre-population behavior in `BookingsController#new`.
- There is no nested hotel resource routing for the availability endpoint; hotel scoping is handled by `HotelScoped` via `current_hotel`, consistent with how `BookingsController` works.

---

## Decision 2 — Service Object Boundaries

### Context

The current `BookingsController#create` action builds, validates, and saves a booking inline. It sets `status: :confirmed` directly, has no deposit logic, and enqueues nothing. As business rules grow (deposit calculation, job enqueue, minimum stay enforcement), keeping this in the controller violates single responsibility and makes the logic impossible to test without a full request stack.

Two service objects are introduced. Their scope must be defined precisely so the rails-developer and notifications-specialist can implement against a stable interface.

### Decision

**Two service objects with the following public interfaces:**

#### `AvailabilityQuery`

Location: `app/services/availability_query.rb`

```ruby
# Returns an ActiveRecord::Relation of Room records available for the
# given date range within the hotel. Optionally filtered by room_type.
#
# AvailabilityQuery.call(
#   hotel:      Hotel,
#   check_in:   Date,
#   check_out:  Date,
#   room_type:  String | nil   # e.g. 'suite' — optional
# ) => ActiveRecord::Relation<Room>
AvailabilityQuery.call(hotel:, check_in:, check_out:, room_type: nil)
```

This service is read-only. It wraps and extends the existing `Room.available_for` scope. It must exclude rooms with overlapping bookings in any of the following statuses: `pending`, `confirmed`, `checked_in`. The current `Room.available_for` scope only excludes `confirmed` and `checked_in` — it must be updated to also exclude `pending` as part of TASK-007 so that a room reserved but not yet confirmed is not shown as available.

The service returns a plain ActiveRecord relation. Callers can chain further scopes (e.g., `.order`, `.limit`) if needed.

#### `BookingCreator`

Location: `app/services/booking_creator.rb`

```ruby
# Orchestrates booking creation: builds the record, runs validations,
# calculates deposit, persists, and enqueues the confirmation job.
#
# BookingCreator.call(
#   params:       ActionController::Parameters,
#   hotel:        Hotel,
#   current_user: User
# ) => { success: Boolean, booking: Booking }
BookingCreator.call(params:, hotel:, current_user:)
```

The service always returns a hash with `:success` and `:booking` keys. On failure, `booking.errors` is populated. The controller reads `result[:success]` to decide whether to redirect or re-render.

The internal orchestration sequence is:

1. Build a `Booking` in `pending` status (not `confirmed` — the controller's current hardcoded assignment is removed).
2. Calculate `total_price` (handled by the existing `before_create :calculate_total_price` callback — service does not duplicate this).
3. Evaluate deposit requirement: if `booking.nights > 7`, set `deposit_required: true` and `deposit_amount: total_price * 0.5`.
4. Attempt `booking.save`. On failure, return `{ success: false, booking: booking }`.
5. On success, transition status to `confirmed` and persist (single additional update or set prior to save — implementation detail for the developer).
6. Enqueue `BookingConfirmationJob.perform_later(booking.id)`.
7. Return `{ success: true, booking: booking }`.

`BookingsController#create` is updated to delegate entirely to `BookingCreator.call` and read the result hash.

### Rationale

`AvailabilityQuery` is query-only because mixing persistence into a search service creates an awkward dependency and makes the service harder to test and reuse. It returns a relation (not an array) so the caller retains full query composability — the availability calendar can request a month's worth of data in one query if needed.

`BookingCreator` handles orchestration because the controller should not know the order of operations: validate, set deposit, save, enqueue. That sequence is a business rule, not a routing concern. Returning a result hash (rather than raising exceptions) keeps the controller's `if/else` branch clean and avoids rescue blocks in the controller layer.

Both service objects are plain Ruby objects. They inherit from nothing. They expose `.call` as a class method that instantiates and delegates to an instance method, following the conventional service object pattern already familiar to Rails developers.

### Consequences

- `BookingsController#create` shrinks to a delegation call plus a redirect/render branch.
- Deposit logic (`deposit_required`, `deposit_amount`) lives exclusively in `BookingCreator`. The model's `before_create` callback only handles `calculate_total_price` and `flag_deposit_required` (the boolean flag) — the actual `deposit_amount` decimal is set by the service before save.
- `AvailabilityQuery` is the canonical source of room availability across the entire feature. `BookingsController#new` should also be updated to call `AvailabilityQuery.call` instead of calling `Room.available_for` directly, so the `pending` status exclusion is consistent everywhere.
- Unit tests for both services can be written without spinning up a controller stack.

---

## Decision 3 — Status Workflow and Transition Enforcement

### Context

The `Booking` model defines five statuses: `pending`, `confirmed`, `checked_in`, `checked_out`, `cancelled`. The controller currently enforces transitions inline (e.g., `if @booking.status_confirmed?` before calling `update(status: :checked_in)`). There is no validation at the model level preventing an invalid transition. A `no_show` state is needed for confirmed bookings where the guest never arrived.

### Decision

**Add `no_show` to the enum. Enforce valid transitions at the model level via a `validate :valid_status_transition` validation.**

Updated enum (in `app/models/booking.rb`):

```ruby
enum :status, {
  pending:     'pending',
  confirmed:   'confirmed',
  checked_in:  'checked_in',
  checked_out: 'checked_out',
  cancelled:   'cancelled',
  no_show:     'no_show'
}, prefix: true
```

Valid transitions:

| From          | Allowed To                        |
|---------------|-----------------------------------|
| `pending`     | `confirmed`, `cancelled`          |
| `confirmed`   | `checked_in`, `cancelled`, `no_show` |
| `checked_in`  | `checked_out`                     |
| `checked_out` | (terminal — no transitions)       |
| `cancelled`   | (terminal — no transitions)       |
| `no_show`     | (terminal — no transitions)       |

The `valid_status_transition` private validation method reads `status_was` (the previous value from ActiveModel dirty tracking) and `status` (the new value) and adds an error to `:status` if the transition is not in the allowed map.

The `active` scope currently includes `pending`, `confirmed`, `checked_in`. It must remain as-is — `no_show` is not an active booking.

A migration is required to add `no_show` to the database check constraint on the `status` column (TASK-004).

### Rationale

Enforcing transitions at the model level means no controller can accidentally place a booking into an invalid state regardless of how it updates the record — whether via a controller action, a Rails console, a background job, or a data migration. The controller-level guards (`if @booking.status_confirmed?`) become a UX convenience (fast path to a clean flash message) rather than the only enforcement layer. The model is the last line of defense.

Model-level enforcement also means the validation is covered by model specs without needing a full request stack.

`no_show` must be terminal because there is no business process to recover a no-show booking. If a guest arrives late, a receptionist creates a new booking.

### Consequences

- The existing controller actions (`check_in`, `check_out`, `cancel`) retain their guard checks for UX clarity (flash messages) but can be simplified — the model will reject invalid transitions regardless.
- A new `no_show` controller action is added to `BookingsController` (TASK-009), authorized by `BookingPolicy#no_show?` (admin and receptionist only).
- The `no_show` route is a `patch` member action on `:bookings`, consistent with `check_in`, `check_out`, and `cancel`.
- Booking index filter by status must handle `no_show` as a valid filter param after TASK-004 lands.
- Factory traits for `:no_show` bookings are needed in `spec/factories/bookings.rb` (TASK-028).

---

## Decision 4 — Cancellation Policy Enforcement

### Context

When a booking is cancelled, the reason should be recorded for audit purposes and guest communication. There is also a soft 24-hour cancellation policy (cancellations within 24 hours of check-in may incur a fee). The question is where to enforce these rules: model, service, or controller.

### Decision

**Enforce at the model level. `cancellation_reason` is required when transitioning to `cancelled` status. The 24-hour policy is a soft UI warning only.**

Specifically:

- A `cancellation_reason text` column is added to `bookings` (TASK-004).
- A `validate :cancellation_policy` validation (private, runs on update) checks: if `status` is changing to `cancelled` and `cancellation_reason` is blank, add an error to `:cancellation_reason`.
- The `cancel` action in `BookingsController` is updated to permit `cancellation_reason` in `booking_params` and pass it through to the model.
- The cancel form in the UI (`_cancel_form.html.erb`, TASK-016) includes a required `cancellation_reason` textarea.

The 24-hour check-in proximity warning:

- Calculated in the view or Stimulus controller: if `booking.check_in <= Date.today + 1`, display a warning banner ("Cancelling within 24 hours of check-in — late cancellation fee may apply").
- This is a display-only warning. The model does not block the cancellation. Receptionists need override capability — blocking would require a supervisor approval flow that is out of scope for this sprint.

### Rationale

`cancellation_reason` presence is a data integrity requirement, not a business flow rule. It belongs at the model level for the same reason `valid_status_transition` belongs there: no path through the system should be able to cancel a booking without capturing a reason, including console operations and future API endpoints.

The 24-hour policy is deliberately a soft warning because receptionists handle exceptions constantly (guests with extenuating circumstances, corporate accounts with negotiated terms). A hard block would require a permission escalation workflow. A visible warning achieves the policy goal — the receptionist is informed — without creating an operational bottleneck. This decision can be revisited if the business requires hard enforcement.

### Consequences

- `booking_params` in `BookingsController` is extended to permit `cancellation_reason`.
- `BookingCancellationJob` (TASK-020) receives the `booking_id` and can read `booking.cancellation_reason` to include it in the cancellation email.
- Model specs must cover: cancellation rejected without reason, cancellation accepted with reason, no error raised when changing to non-cancelled statuses (the validation should be conditional).
- The 24-hour warning logic is in the view layer — it is not a model method and is not tested via model specs.

---

## Decision 5 — Deposit Logic

### Context

Bookings longer than 7 nights require a 50% deposit. The existing `Booking` model has `total_price` calculated in a `before_create` callback. No deposit fields exist yet. The question is where deposit logic lives: model callback, service object, or controller.

### Decision

**Deposit calculation lives in `BookingCreator`. Two columns are added to `bookings`: `deposit_required boolean default false not null` and `deposit_amount decimal(10,2)` (nullable).**

Calculation rules:

- `total_price = room.price_per_night * nights` (already handled by `before_create :calculate_total_price`).
- If `nights > 7`: set `deposit_required = true`, `deposit_amount = total_price * 0.5`.
- If `nights <= 7`: `deposit_required = false`, `deposit_amount = nil`.

`BookingCreator` sets these fields on the booking object before calling `save`. Because `total_price` is set by a `before_create` callback, the service calculates deposit amount after `save` is called or calculates it independently using `room.price_per_night * nights` before save. Implementation note for the developer: calculate `nights` and `total_price` inline in the service before save rather than relying on the callback order, to avoid a timing dependency.

The `deposit_amount` field is stored, not derived on read, because the deposit is locked at booking creation time regardless of subsequent price changes to the room.

### Rationale

Deposit logic is in `BookingCreator` (not the model) because it is an application-level business rule that applies only at creation time, not at every save. Putting it in a model callback would fire on every `update` call, requiring guards to prevent recalculation. It is not in the controller because controllers should not contain financial calculation logic.

The 7-night threshold and 50% rate are currently hardcoded in the service. If these become configurable per-hotel (e.g., `hotels.deposit_threshold_nights`, `hotels.deposit_percentage`), the service is the right place to read those hotel-level settings. That extension is out of scope for this sprint but the design does not prevent it.

Storing `deposit_amount` at creation time prevents retroactive recalculation if `price_per_night` changes on the room record after the booking is made.

### Consequences

- A migration adds `deposit_required` and `deposit_amount` to `bookings`, and policy columns (`min_stay_nights`, `check_in_time`, `check_out_time`) to `hotels` (TASK-006).
- The booking form (TASK-015) must display a deposit notice when `nights > 7`. This is a client-side calculation driven by the `booking-form` Stimulus controller reading the date fields — it does not require a server round-trip.
- The confirmation email (TASK-019) includes deposit details when `booking.deposit_required` is true.
- Model specs assert that `deposit_required` and `deposit_amount` are set correctly for bookings created via `BookingCreator` — not via direct `Booking.create` — since the logic lives in the service.

---

## Decision 6 — Background Job Strategy

### Context

Two asynchronous operations are needed: sending a booking confirmation email after successful creation, and sending a cancellation email after a booking is cancelled. The project already has Solid Queue configured (`gem "solid_queue"` in Gemfile). The question is: where are jobs enqueued, which queue do they use, and what are the rules around `perform_now` vs `perform_later`?

### Decision

**Two jobs: `BookingConfirmationJob` and `BookingCancellationJob`, both using `queue_as :default`. Jobs are enqueued from service objects and controllers respectively. Model callbacks are prohibited from enqueuing jobs. `perform_now` is never used in production code paths.**

Enqueue points:

| Job | Enqueued from | Trigger |
|-----|---------------|---------|
| `BookingConfirmationJob` | `BookingCreator#call` | After successful `booking.save` |
| `BookingCancellationJob` | `BookingsController#cancel` | After successful status update to `cancelled` |

Both jobs:

- Accept a single `booking_id` integer argument.
- Reload the booking inside the job body with `Booking.includes(:guest, :room, :hotel).find(booking_id)` to avoid stale data.
- Call the appropriate `BookingMailer` action with `deliver_now` (synchronous delivery inside the async job context is correct — `deliver_later` inside a job creates a double-async pattern that complicates error handling).
- Use `rescue ActiveRecord::RecordNotFound` to handle the case where a booking is deleted between enqueue and execution (log and return — do not raise).

Rules for all jobs in this feature:

- Always `perform_later` at the call site. Never `perform_now` in production code paths. `perform_now` is permitted only in test environments where `perform_enqueued_jobs` is not available.
- No job enqueue from model callbacks (`after_create`, `after_update`, etc.). Model callbacks make it impossible to test models in isolation and create implicit side effects that are hard to trace.

### Rationale

Solid Queue with the `:default` queue is the correct choice because this application has no latency-differentiated job tiers at this stage. Adding multiple named queues (`:critical`, `:mailers`, `:low`) requires configuring worker processes per queue, which adds operational overhead without benefit at current scale. One queue, one worker process pool — simple to operate.

Jobs are enqueued from service objects and controllers (not models) because:

1. Models should be pure data and business rule containers. Side effects (network calls, job enqueue) in model callbacks are hidden dependencies that violate the principle of least surprise.
2. Testing a model with a callback that enqueues a job requires either stubbing the job class or running with `perform_enqueued_jobs`, both of which couple model specs to infrastructure.
3. Service objects and controllers have explicit, readable control flow — it is obvious from reading `BookingCreator` that a job is enqueued on success.

`BookingCancellationJob` is enqueued from the controller (not a service) because cancellation is currently a direct controller action without a dedicated service object. If a `BookingCanceller` service is introduced in a future sprint, the enqueue point moves there.

### Consequences

- `BookingConfirmationJob` is enqueued by `BookingCreator`, not by `BookingsController`. The controller does not need to know a job exists.
- `BookingCancellationJob` is enqueued by `BookingsController#cancel` after a successful `@booking.update`. The cancel action must check `result` before enqueuing — do not enqueue if the update failed.
- RSpec job specs use `have_enqueued_job` matcher with `perform_enqueued_jobs: false` (the default). Mailer specs use `ActionMailer::Base.deliveries` in isolation from the job layer.
- Solid Queue worker must be running in development and production for jobs to process. The existing `Procfile` or Kamal configuration is responsible for this — outside the scope of this feature.
- If a job fails (e.g., email provider timeout), Solid Queue retries with its default retry policy. No custom retry configuration is needed for this sprint.

---

## Summary Table

| Decision | Choice |
|----------|--------|
| Availability search routing | Dedicated `AvailabilityController` at `GET /availability` |
| Turbo Frame name | `"availability_results"` |
| Service object: query | `AvailabilityQuery.call(hotel:, check_in:, check_out:, room_type: nil)` returns AR relation |
| Service object: creation | `BookingCreator.call(params:, hotel:, current_user:)` returns `{ success:, booking: }` |
| New status | `no_show` added to enum; terminal state |
| Transition enforcement | Model-level `validate :valid_status_transition` |
| Cancellation reason | Required at model level; 24h policy is UI warning only |
| Deposit calculation | In `BookingCreator`; stored in `deposit_required` + `deposit_amount` on booking |
| Deposit threshold | `nights > 7` triggers 50% of `total_price` |
| Job queue | `Solid Queue`, `:default` queue for all booking jobs |
| Job enqueue location | Service objects / controllers — never model callbacks |
| Job execution | Always `perform_later`; never `perform_now` in production paths |

---

## Out of Scope

The following were considered and explicitly deferred:

- **Hard 24-hour cancellation block:** requires supervisor approval flow.
- **Per-hotel deposit configuration:** `deposit_threshold_nights` and `deposit_percentage` as hotel columns; hardcoded for this sprint.
- **Separate job queues per priority:** single `:default` queue is sufficient at current scale.
- **`BookingCanceller` service object:** cancellation logic is simple enough to remain in the controller for this sprint.
- **Online guest-facing booking portal:** internal staff tool only in this sprint.
