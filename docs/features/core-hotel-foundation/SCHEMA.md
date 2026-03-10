# Core Hotel Foundation — Database Schema

Feature: core-hotel-foundation
Status: Architecture Complete
Date: 2026-03-10
Author: Solution Architect

---

## Entity Relationship Diagram

```
+------------------+          +------------------+
|     hotels       |          |     users        |
+------------------+          +------------------+
| id               |<----+    | id               |
| name             |     |    | email            |
| address          |     |    | encrypted_password|
| phone            |     |    | first_name       |
| email            |     |    | last_name        |
| timezone         |     +----| hotel_id (FK)    |
| created_at       |          | role             |
| updated_at       |          | active           |
+------------------+          | created_at       |
        |                     | updated_at       |
        |                     +------------------+
        | 1
        |
        * (many)
+------------------+
|      rooms       |
+------------------+
| id               |
| number           |          +------------------+
| floor            |          |     guests       |
| room_type        |          +------------------+
| capacity         |          | id               |
| price_per_night  |          | first_name       |
| amenities (jsonb)|          | last_name        |
| status           |          | email            |
| hotel_id (FK)    |          | phone            |
| created_at       |          | id_type          |
| updated_at       |          | id_number        |
+------------------+          | notes            |
        |                     | created_at       |
        | 1                   | updated_at       |
        |                     +------------------+
        * (many)                      | 1
+------------------+                  |
|    bookings      |                  | (many)
+------------------+                  |
| id               |<-----------------+
| check_in         |
| check_out        |
| guests_count     |
| status           |
| special_requests |
| total_price      |
| room_id (FK)     |
| guest_id (FK)    |
| hotel_id (FK)    |
| created_at       |
| updated_at       |
+------------------+
```

---

## Table Definitions

### hotels

| Column     | Type     | Constraints             | Notes                           |
|------------|----------|-------------------------|---------------------------------|
| id         | bigint   | PK, NOT NULL            | Auto-generated                  |
| name       | string   | NOT NULL                | Hotel display name              |
| address    | text     | NOT NULL                | Full street address             |
| phone      | string   | NOT NULL                | Contact phone number            |
| email      | string   | NOT NULL, UNIQUE        | Contact email                   |
| timezone   | string   | NOT NULL, DEFAULT 'UTC' | IANA timezone identifier        |
| created_at | datetime | NOT NULL                |                                 |
| updated_at | datetime | NOT NULL                |                                 |

Active Storage attachment: `logo` (one-to-one via active_storage_attachments)

---

### rooms

| Column          | Type     | Constraints                     | Notes                                              |
|-----------------|----------|---------------------------------|----------------------------------------------------|
| id              | bigint   | PK, NOT NULL                    |                                                    |
| number          | string   | NOT NULL                        | e.g. "101", "P2B" — string supports alphanumeric  |
| floor           | integer  | NOT NULL                        | Floor level the room is on                         |
| room_type       | string   | NOT NULL                        | Enum: single/double/suite/deluxe                   |
| capacity        | integer  | NOT NULL                        | Max number of guests                               |
| price_per_night | decimal  | NOT NULL, precision 10, scale 2 | Stored as exact decimal, never float               |
| amenities       | jsonb    | NOT NULL, DEFAULT '{}'          | Hash/array of room amenities                       |
| status          | string   | NOT NULL, DEFAULT 'available'   | Enum: available/occupied/cleaning/maintenance      |
| hotel_id        | bigint   | NOT NULL, FK -> hotels(id)      | Owning hotel                                       |
| created_at      | datetime | NOT NULL                        |                                                    |
| updated_at      | datetime | NOT NULL                        |                                                    |

Unique constraint: (hotel_id, number) — room numbers are unique per hotel, not globally.

Check constraints (DB level):
- capacity > 0
- price_per_night >= 0

---

### guests

| Column     | Type     | Constraints      | Notes                                              |
|------------|----------|------------------|----------------------------------------------------|
| id         | bigint   | PK, NOT NULL     |                                                    |
| first_name | string   | NOT NULL         |                                                    |
| last_name  | string   | NOT NULL         |                                                    |
| email      | string   | NOT NULL, UNIQUE | Used as guest identity anchor                      |
| phone      | string   |                  | Optional — some guests may not provide             |
| id_type    | string   |                  | Enum: passport/national_id/drivers_license         |
| id_number  | string   |                  | Government ID number — nullable until check-in     |
| notes      | text     |                  | Internal staff notes, preferences, flags           |
| created_at | datetime | NOT NULL         |                                                    |
| updated_at | datetime | NOT NULL         |                                                    |

Note: id_type and id_number are intentionally nullable at creation time. A guest can be
registered during an online booking before their ID is verified at check-in. The application
layer (CheckInService) enforces their presence before a booking reaches checked_in status.

---

### bookings

| Column           | Type     | Constraints                     | Notes                                                    |
|------------------|----------|---------------------------------|----------------------------------------------------------|
| id               | bigint   | PK, NOT NULL                    |                                                          |
| check_in         | date     | NOT NULL                        | Arrival date (date only; check-in time is policy-driven) |
| check_out        | date     | NOT NULL                        | Departure date                                           |
| guests_count     | integer  | NOT NULL, DEFAULT 1             | Number of guests in this booking                         |
| status           | string   | NOT NULL, DEFAULT 'pending'     | Enum: pending/confirmed/checked_in/checked_out/cancelled |
| special_requests | text     |                                 | Freeform guest requests                                  |
| total_price      | decimal  | NOT NULL, precision 10, scale 2 | Calculated at booking creation, stored for history       |
| room_id          | bigint   | NOT NULL, FK -> rooms(id)       |                                                          |
| guest_id         | bigint   | NOT NULL, FK -> guests(id)      |                                                          |
| hotel_id         | bigint   | NOT NULL, FK -> hotels(id)      | Denormalized — avoids join on every dashboard query      |
| created_at       | datetime | NOT NULL                        |                                                          |
| updated_at       | datetime | NOT NULL                        |                                                          |

Check constraints (DB level):
- check_out > check_in
- guests_count > 0

---

### users (staff — migration: 20260310000005_devise_create_users.rb)

The User migration is generated by Devise and extended with hotel staff attributes.
Devise modules enabled: Authenticatable, Recoverable, Rememberable, Trackable, Lockable.

| Column                  | Type     | Constraints                       | Notes                                              |
|-------------------------|----------|-----------------------------------|----------------------------------------------------|
| id                      | bigint   | PK, NOT NULL                      |                                                    |
| email                   | string   | NOT NULL, UNIQUE, DEFAULT ''      | Login credential                                   |
| encrypted_password      | string   | NOT NULL, DEFAULT ''              | Devise bcrypt hash                                 |
| first_name              | string   | NOT NULL                          |                                                    |
| last_name               | string   | NOT NULL                          |                                                    |
| role                    | string   | NOT NULL, DEFAULT 'receptionist'  | Enum: admin/receptionist/housekeeping/guest        |
| hotel_id                | integer  | FK -> hotels(id), nullable        | NULL = super-admin spanning all hotels             |
| active                  | boolean  | NOT NULL, DEFAULT true            | Soft-disable staff accounts without deletion       |
| reset_password_token    | string   | UNIQUE                            | Devise — Recoverable                               |
| reset_password_sent_at  | datetime |                                   | Devise — Recoverable                               |
| remember_created_at     | datetime |                                   | Devise — Rememberable                              |
| sign_in_count           | integer  | NOT NULL, DEFAULT 0               | Devise — Trackable                                 |
| current_sign_in_at      | datetime |                                   | Devise — Trackable                                 |
| last_sign_in_at         | datetime |                                   | Devise — Trackable                                 |
| current_sign_in_ip      | string   |                                   | Devise — Trackable                                 |
| last_sign_in_ip         | string   |                                   | Devise — Trackable                                 |
| failed_attempts         | integer  | NOT NULL, DEFAULT 0               | Devise — Lockable                                  |
| unlock_token            | string   | UNIQUE                            | Devise — Lockable                                  |
| locked_at               | datetime |                                   | Devise — Lockable                                  |
| created_at              | datetime | NOT NULL                          |                                                    |
| updated_at              | datetime | NOT NULL                          |                                                    |

Note on hotel_id nullability: hotel_id uses a plain integer (not t.references) in the Devise
migration so it can remain nullable. A super-admin user (hotel_id IS NULL) has access across
all hotels. Regular staff always have a hotel_id set.

---

## Enum Definitions

### Room: room_type
| Value   | Description                            |
|---------|----------------------------------------|
| single  | One single/twin bed, 1 guest max       |
| double  | One double/queen bed, 2 guests typical |
| suite   | Multi-room luxury suite                |
| deluxe  | Premium room, enhanced amenities       |

### Room: status
| Value       | Description                                  |
|-------------|----------------------------------------------|
| available   | Ready to be booked and occupied              |
| occupied    | Guest currently in the room                  |
| cleaning    | Post-checkout housekeeping in progress       |
| maintenance | Room taken offline for repairs               |

### Guest: id_type
| Value           | Description                   |
|-----------------|-------------------------------|
| passport        | International passport        |
| national_id     | Government-issued national ID |
| drivers_license | Driver's license              |

### Booking: status
| Value       | Description                                           |
|-------------|-------------------------------------------------------|
| pending     | Created, awaiting confirmation (e.g. payment)         |
| confirmed   | Payment confirmed, room reserved                      |
| checked_in  | Guest has arrived and checked in                      |
| checked_out | Guest has departed, room released to cleaning         |
| cancelled   | Booking voided — room freed                           |

### User: role
| Value        | Description                                        |
|--------------|----------------------------------------------------|
| admin        | Full access — hotel config, all staff, all reports |
| receptionist | Manage bookings, check-in/out, guest records       |
| housekeeping | View room assignments, update room status only     |
| guest        | Read-only portal access for their own bookings     |

---

## Index Strategy

| Table    | Index                              | Type   | Rationale                                                   |
|----------|------------------------------------|--------|-------------------------------------------------------------|
| hotels   | (email)                            | UNIQUE | Uniqueness enforcement + fast lookup by email               |
| rooms    | (hotel_id)                         | INDEX  | All room queries are hotel-scoped (created by t.references) |
| rooms    | (hotel_id, number)                 | UNIQUE | Room numbers unique within a hotel                          |
| rooms    | (status)                           | INDEX  | Frequent filter: find all available rooms                   |
| rooms    | (hotel_id, status)                 | INDEX  | Composite: available rooms in a specific hotel              |
| rooms    | (amenities)                        | GIN    | JSONB containment queries (filter rooms by amenity)         |
| guests   | (email)                            | UNIQUE | Guest deduplication and fast lookups                        |
| bookings | (room_id)                          | INDEX  | All bookings for a room (via t.references)                  |
| bookings | (guest_id)                         | INDEX  | All bookings for a guest (via t.references)                 |
| bookings | (hotel_id)                         | INDEX  | Scope all bookings to a hotel (via t.references)            |
| bookings | (status)                           | INDEX  | Filter by booking status across queries                     |
| bookings | (check_in, check_out)              | INDEX  | Date range occupancy report queries                         |
| bookings | (room_id, check_in, check_out)     | INDEX  | Overlap conflict detection — double-booking prevention      |
| bookings | (hotel_id, status)                 | INDEX  | Dashboard: confirmed bookings at hotel X                    |
| users    | (email)                            | UNIQUE | Devise authentication lookup                                |
| users    | (hotel_id)                         | INDEX  | Scope staff list to a hotel                                 |
| users    | (reset_password_token)             | UNIQUE | Devise password reset                                       |
| users    | (unlock_token)                     | UNIQUE | Devise account unlock                                       |

---

## Database-Level Constraints

### NOT NULL constraints
All foreign keys, enum columns, and business-critical fields carry NOT NULL at the database
level, not just application level. This is deliberate: DB constraints survive bugs, console
scripting, and data import scripts that bypass ActiveRecord validations.

### Check Constraints

```sql
-- bookings: checkout must be strictly after checkin
ALTER TABLE bookings
  ADD CONSTRAINT check_checkout_after_checkin
  CHECK (check_out > check_in);

-- bookings: guests_count must be positive
ALTER TABLE bookings
  ADD CONSTRAINT check_guests_count_positive
  CHECK (guests_count > 0);

-- rooms: capacity must be positive
ALTER TABLE rooms
  ADD CONSTRAINT check_room_capacity_positive
  CHECK (capacity > 0);

-- rooms: price must be non-negative (free rooms are valid)
ALTER TABLE rooms
  ADD CONSTRAINT check_room_price_non_negative
  CHECK (price_per_night >= 0);
```

All four constraints are declared in the respective migration files using
`add_check_constraint` — they are not post-hoc ALTER statements.

### Foreign Key Constraints
All FK columns use `ON DELETE RESTRICT` (Rails default). This prevents orphaned bookings
when a room or guest is deleted. Deletion of hotels, rooms, or guests with existing
bookings must go through application-layer archiving, not raw DB deletes.

Exception: users.hotel_id uses `ON DELETE RESTRICT` as well — deleting a hotel with
active staff accounts is blocked at the DB level, forcing an explicit staff reassignment
or deactivation flow first.

---

## Association Map

```ruby
Hotel
  has_many :rooms,    dependent: :destroy
  has_many :bookings, dependent: :destroy
  has_many :users,    dependent: :restrict_with_error  # force explicit staff handling
  has_one_attached :logo

Room
  belongs_to :hotel
  has_many   :bookings, dependent: :restrict_with_error

Guest
  has_many :bookings, dependent: :restrict_with_error

Booking
  belongs_to :hotel
  belongs_to :room
  belongs_to :guest

User
  belongs_to :hotel, optional: true  # super-admins have no hotel scope
```

---

## Migration Execution Order

Migrations must be run in this order due to FK dependencies:

```
1. 20260310000001_create_hotels.rb       — no FK dependencies
2. 20260310000002_create_rooms.rb        — depends on hotels
3. 20260310000003_create_guests.rb       — no FK dependencies
4. 20260310000004_create_bookings.rb     — depends on rooms, guests, hotels
5. 20260310000005_devise_create_users.rb — depends on hotels
```

`rails db:migrate` handles ordering by timestamp automatically.

---

## Design Decisions

### Why hotel_id is denormalized onto bookings
A booking belongs to a room, which belongs to a hotel. The hotel_id on bookings is
technically derivable via a join. It is stored directly because:
1. All operational dashboards filter by hotel first — direct column avoids a join on every query.
2. It allows a composite index on (hotel_id, status) for the most common read pattern.
3. Enforcing hotel consistency (room's hotel == booking's hotel) is the service layer's
   responsibility (BookingCreationService validates this on write).

### Why total_price is stored on the booking
total_price is calculated at booking creation time and stored as a snapshot. Room prices
change over time. Deriving it from the current room price would corrupt historical reports
and audits. Storing it is the correct accounting model — it represents what the guest agreed
to pay at booking time.

### Why amenities is jsonb, not a join table
Amenities are read-heavy, filter-light, and highly variable across hotel categories. A join
table adds write complexity and N+1 risk for no meaningful query benefit at this scale. The
GIN index provides efficient JSONB containment queries when filtering is needed. If amenities
later require a taxonomy with pricing implications (e.g., chargeable add-ons), they can be
extracted to a separate table in a targeted migration without disrupting the current schema.

### Why guests are not users
The Guest model represents hotel guests (customers). The User model represents staff members
who authenticate to operate the system. Conflating them would pollute the authentication
model with guest data and complicate role-based access control. A guest can optionally be
linked to a User account in a future phase to enable a self-service booking portal.

### Why rooms.number is a string, not an integer
Real hotel room numbers are not always numeric. Common patterns include "101A", "PH1"
(penthouse), "B2" (basement). Using a string column with a unique index per hotel
accommodates all naming schemes without schema changes.
