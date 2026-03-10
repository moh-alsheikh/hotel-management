# Core Hotel Foundation — Service Layer Architecture

Feature: core-hotel-foundation
Status: Architecture Complete
Date: 2026-03-10
Author: Solution Architect

---

## Philosophy

Service objects encapsulate operations that span multiple models, enforce business rules
that do not belong on a single model, and produce explicit, testable outcomes. Each service
follows the command pattern:

- Single public method: `call`
- Returns a result object with `success?`, `payload`, and `errors`
- Raises no exceptions for business rule failures — only for programmer errors
- Wraps multi-step operations in a database transaction
- Emits domain events (via ActiveSupport::Notifications or a future event bus) where appropriate

Location: `app/services/`

---

## Result Object (Shared)

All services return an instance of `ServiceResult`. A lightweight value object defined once
and reused by every service.

```
app/services/service_result.rb

Attributes:
  success  : Boolean
  payload  : Object  — the primary return value (model instance, hash, etc.)
  errors   : Array<String>  — human-readable error messages

Methods:
  success?  -> Boolean
  failure?  -> Boolean
```

---

## Services

---

### 1. BookingCreationService

**File:** `app/services/booking_creation_service.rb`

**Purpose:**
Creates a new booking after validating all business rules that span Room, Guest, Hotel, and
Booking. This is the most critical service in the system — it guards against double-bookings
and enforces room capacity and hotel consistency rules.

**Why a service and not a model callback:**
Double-booking prevention requires a row-level lock on the bookings table for the relevant
room and date range. That locking logic does not belong on the Booking model itself, which
has no awareness of concurrency. The service wraps this in a transaction with the correct
isolation.

**Inputs:**

| Parameter        | Type    | Required | Description                                     |
|------------------|---------|----------|-------------------------------------------------|
| hotel_id         | Integer | Yes      | Hotel context for scoping and denormalization   |
| room_id          | Integer | Yes      | Room to be booked                               |
| guest_id         | Integer | Yes      | Guest making the booking                        |
| check_in         | Date    | Yes      | Arrival date                                    |
| check_out        | Date    | Yes      | Departure date                                  |
| guests_count     | Integer | Yes      | Number of guests (validated against room capacity) |
| special_requests | String  | No       | Freeform guest requests                         |
| created_by       | User    | Yes      | Staff member performing the action (for audit)  |

**Outputs:**

| Outcome | payload           | errors                            |
|---------|-------------------|-----------------------------------|
| Success | Booking instance  | []                                |
| Failure | nil               | ["Room is not available for these dates", ...] |

**Key Logic:**

1. Load and validate Room belongs to the given Hotel — prevents cross-hotel booking
2. Validate Room status is `available` (not maintenance or occupied)
3. Validate guests_count does not exceed room capacity
4. Validate check_out > check_in (belt-and-suspenders — DB constraint also enforces)
5. Open a database transaction with serializable isolation
6. Lock the target room row with `FOR UPDATE` to prevent concurrent bookings
7. Query for overlapping bookings on this room that are not cancelled:
   ```sql
   WHERE room_id = ? AND status NOT IN ('cancelled')
     AND check_in < ? AND check_out > ?
   ```
8. If overlap found: rollback, return failure with "Room is already booked for these dates"
9. Calculate total_price: (check_out - check_in).to_i * room.price_per_night
10. Create Booking record with status: 'pending'
11. Commit transaction
12. Fire `booking.created` notification for downstream consumers (email, audit log)
13. Return ServiceResult.success(payload: booking)

**Concurrency note:**
The `FOR UPDATE` row lock on the room record ensures that two simultaneous requests for the
same room and overlapping dates cannot both pass the overlap check. Without this lock, a
TOCTOU race condition would allow double-booking under load.

---

### 2. BookingConfirmationService

**File:** `app/services/booking_confirmation_service.rb`

**Purpose:**
Transitions a booking from `pending` to `confirmed`. In a future phase this would integrate
with a payment gateway — for now it handles the status transition and any associated business
rules cleanly, so payment can be wired in without restructuring.

**Inputs:**

| Parameter  | Type    | Required | Description                              |
|------------|---------|----------|------------------------------------------|
| booking_id | Integer | Yes      | Booking to confirm                       |
| confirmed_by | User  | Yes      | Staff member performing the confirmation |

**Outputs:**

| Outcome | payload          | errors                            |
|---------|------------------|-----------------------------------|
| Success | Booking instance | []                                |
| Failure | nil              | ["Booking is not in pending state"] |

**Key Logic:**

1. Load Booking, raise ActiveRecord::RecordNotFound if missing
2. Validate current status is `pending` — only pending bookings can be confirmed
3. Update status to `confirmed`
4. Fire `booking.confirmed` notification
5. Return ServiceResult.success(payload: booking)

---

### 3. CheckInService

**File:** `app/services/check_in_service.rb`

**Purpose:**
Handles the guest arrival workflow. Transitions the booking to `checked_in` and the room to
`occupied`. Validates that the guest's identity document is on file before allowing check-in —
a compliance requirement for most jurisdictions.

**Inputs:**

| Parameter    | Type    | Required | Description                                  |
|--------------|---------|----------|----------------------------------------------|
| booking_id   | Integer | Yes      | Booking being checked into                   |
| checked_in_by | User   | Yes      | Receptionist performing check-in             |

**Outputs:**

| Outcome | payload          | errors                                              |
|---------|------------------|-----------------------------------------------------|
| Success | Booking instance | []                                                  |
| Failure | nil              | ["Booking is not confirmed", "Guest ID not on file"] |

**Key Logic:**

1. Load Booking with Room and Guest eagerly loaded
2. Validate booking status is `confirmed`
3. Validate check_in date is today or earlier (cannot check in early without policy override)
4. Validate Guest has id_type and id_number present (compliance check)
5. Open transaction:
   a. Update booking.status to `checked_in`
   b. Update room.status to `occupied`
6. Fire `booking.checked_in` notification
7. Return ServiceResult.success(payload: booking)

---

### 4. CheckOutService

**File:** `app/services/check_out_service.rb`

**Purpose:**
Handles the guest departure workflow. Transitions the booking to `checked_out` and the room to
`cleaning` (not immediately `available` — housekeeping must mark it clean first). This enforces
the real-world room turnover workflow.

**Inputs:**

| Parameter     | Type    | Required | Description                                 |
|---------------|---------|----------|---------------------------------------------|
| booking_id    | Integer | Yes      | Booking being checked out of                |
| checked_out_by | User   | Yes      | Receptionist performing check-out           |

**Outputs:**

| Outcome | payload          | errors                          |
|---------|------------------|---------------------------------|
| Success | Booking instance | []                              |
| Failure | nil              | ["Booking is not checked in"]   |

**Key Logic:**

1. Load Booking with Room
2. Validate booking status is `checked_in`
3. Open transaction:
   a. Update booking.status to `checked_out`
   b. Update room.status to `cleaning`  (room is NOT immediately available)
4. Fire `booking.checked_out` notification
5. Optionally enqueue a HousekeepingNotificationJob to alert the housekeeping team
6. Return ServiceResult.success(payload: booking)

---

### 5. RoomStatusService

**File:** `app/services/room_status_service.rb`

**Purpose:**
Manages all transitions of a room's status field. Enforces the valid state machine and
prevents invalid transitions (e.g., jumping from `occupied` directly to `available`,
bypassing `cleaning`). This is the single point of truth for room status changes —
no other code path should write directly to `room.status`.

**Inputs:**

| Parameter  | Type    | Required | Description                                    |
|------------|---------|----------|------------------------------------------------|
| room_id    | Integer | Yes      | Room to update                                 |
| new_status | String  | Yes      | Target status (available/occupied/cleaning/maintenance) |
| updated_by | User    | Yes      | Staff member making the change (for audit)     |
| reason     | String  | No       | Required when transitioning to maintenance     |

**Outputs:**

| Outcome | payload       | errors                                              |
|---------|---------------|-----------------------------------------------------|
| Success | Room instance | []                                                  |
| Failure | nil           | ["Invalid transition from occupied to available"]   |

**Valid State Transitions:**

```
available   -> occupied     (triggered by CheckInService — not manually settable)
available   -> maintenance  (staff action: room taken offline)
occupied    -> cleaning     (triggered by CheckOutService — not manually settable)
cleaning    -> available    (housekeeping marks room clean)
cleaning    -> maintenance  (problem found during cleaning)
maintenance -> available    (repairs complete)
maintenance -> cleaning     (needs cleaning after maintenance)
```

Transitions marked "not manually settable" can only be triggered by the corresponding
service (CheckInService, CheckOutService). RoomStatusService validates the actor's role
before allowing direct status changes:
- Housekeeping users may only set: cleaning -> available
- Receptionist/Admin users may set any valid manual transition

**Key Logic:**

1. Load Room
2. Look up allowed transitions from a transition table (constant hash, not DB)
3. Validate new_status is an allowed target from current status
4. Validate actor role has permission for this specific transition
5. If new_status is `maintenance`, validate reason is present
6. Update room.status
7. Fire `room.status_changed` notification with old_status, new_status, updated_by, reason
8. Return ServiceResult.success(payload: room)

---

### 6. BookingCancellationService

**File:** `app/services/booking_cancellation_service.rb`

**Purpose:**
Cancels a booking that has not yet been checked in. Frees the room (returns it to
`available` if no other bookings are affected). In a future phase, this would trigger
a refund calculation based on the cancellation policy.

**Inputs:**

| Parameter    | Type    | Required | Description                                   |
|--------------|---------|----------|-----------------------------------------------|
| booking_id   | Integer | Yes      | Booking to cancel                             |
| cancelled_by | User    | Yes      | Person requesting cancellation                |
| reason       | String  | No       | Cancellation reason (stored for reporting)    |

**Outputs:**

| Outcome | payload          | errors                                       |
|---------|------------------|----------------------------------------------|
| Success | Booking instance | []                                           |
| Failure | nil              | ["Cannot cancel a booking that is checked in"] |

**Key Logic:**

1. Load Booking with Room
2. Validate current status is one of: pending, confirmed
   (checked_in bookings must go through CheckOutService — they cannot be simply cancelled)
3. Open transaction:
   a. Update booking.status to `cancelled`
   b. If room.status is `occupied` — this should not happen (guard clause), log and alert
   c. If room.status is anything other than `maintenance`, set room.status to `available`
4. Fire `booking.cancelled` notification
5. Return ServiceResult.success(payload: booking)

---

### 7. GuestUpsertService

**File:** `app/services/guest_upsert_service.rb`

**Purpose:**
Creates a new guest or returns an existing one matched by email. Prevents duplicate guest
records when a returning guest books again. Optionally updates profile fields if the incoming
data differs from the stored record (e.g., updated phone number).

**Inputs:**

| Parameter  | Type   | Required | Description                     |
|------------|--------|----------|---------------------------------|
| email      | String | Yes      | Guest email (deduplication key) |
| first_name | String | Yes      |                                 |
| last_name  | String | Yes      |                                 |
| phone      | String | No       |                                 |
| id_type    | String | No       |                                 |
| id_number  | String | No       |                                 |

**Outputs:**

| Outcome | payload        | errors                          |
|---------|----------------|---------------------------------|
| Success | Guest instance | []                              |
| Failure | nil            | ["Email is invalid", ...]       |

**Key Logic:**

1. Attempt find_or_initialize_by(email: email.downcase.strip)
2. If new record: assign all attributes, validate, save
3. If existing record: update only blank fields (do not overwrite existing data without
   explicit override — this prevents a new booking from clobbering a verified ID number)
4. Return ServiceResult.success(payload: guest)

---

## Service Interaction Diagram

The typical booking lifecycle flows through services in this order:

```
Staff creates booking
        |
        v
GuestUpsertService          <- find or create guest record
        |
        v
BookingCreationService      <- validate availability, lock, create (status: pending)
        |
        v
BookingConfirmationService  <- confirm booking (status: confirmed)
        |
        v
CheckInService              <- guest arrives (status: checked_in, room: occupied)
        |
        v
CheckOutService             <- guest departs (status: checked_out, room: cleaning)
        |
        v
RoomStatusService           <- housekeeping completes (room: available)
```

Cancellation can interrupt the flow at `pending` or `confirmed` only:

```
BookingCreationService -> BookingConfirmationService -> BookingCancellationService
                                                               |
                                                               v
                                                     (room: available)
```

---

## File Structure

```
app/
  services/
    service_result.rb
    booking_creation_service.rb
    booking_confirmation_service.rb
    booking_cancellation_service.rb
    check_in_service.rb
    check_out_service.rb
    room_status_service.rb
    guest_upsert_service.rb

test/
  services/
    booking_creation_service_test.rb
    booking_confirmation_service_test.rb
    booking_cancellation_service_test.rb
    check_in_service_test.rb
    check_out_service_test.rb
    room_status_service_test.rb
    guest_upsert_service_test.rb
```

---

## Testing Strategy

Each service has a dedicated unit test file. Tests use:
- FactoryBot for fixture setup
- DatabaseCleaner for isolation
- No mocking of other services — services are tested with real DB records
- Explicit test cases for every invalid state transition
- Concurrency test for BookingCreationService: two simultaneous calls for the same room
  and dates — exactly one should succeed

Critical test scenarios for BookingCreationService:
1. Happy path: room available, dates valid, guests within capacity
2. Room status is not available (maintenance) — should fail
3. Overlapping dates with existing confirmed booking — should fail
4. guests_count exceeds room capacity — should fail
5. check_out before check_in — should fail
6. room belongs to a different hotel than hotel_id param — should fail
7. Concurrent booking attempt (same room, same dates) — exactly one succeeds
