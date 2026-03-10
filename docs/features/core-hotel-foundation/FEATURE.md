# Feature: core-hotel-foundation

**Type:** New Feature
**Priority:** High (blocks other work)
**Status:** In Development
**Created:** 2026-03-10
**Branch:** feature/core-hotel-foundation

---

## Description

Build the complete foundation for our hotel management system with core entities, user roles, and initial features.

---

## Core Entities

### Hotels
- name, address, phone, email, logo

### Rooms
- number, floor, type, capacity, price, amenities, status (available/occupied/cleaning/maintenance)

### Guests
- first_name, last_name, email, phone, id_type, id_number

### Bookings
- check_in, check_out, guests_count, status, special_requests

---

## User Roles

| Role | Access |
|---|---|
| Admin | Full access to everything |
| Receptionist | Manage bookings, check-in/out |
| Housekeeping | View room status, update cleaning status |
| Guest | View own bookings only |

---

## Initial Features

- [ ] Room grid view with color-coded status
- [ ] Room CRUD for admins
- [ ] Guest registration
- [ ] Simple booking creation
- [ ] Basic dashboard with stats

---

## Tasks

See tasks below — broken down by product-manager.

---

## Acceptance Criteria

- All 4 core models created with validations and associations
- Role-based access control implemented
- Room grid displays real-time status with color coding
- Admins can create/edit/delete rooms
- Guests can be registered and linked to bookings
- Bookings can be created with date validation
- Dashboard shows: total rooms, occupied rooms, today's check-ins/check-outs, occupancy rate
- All models covered by RSpec unit tests
- CI pipeline passes (rubocop + brakeman + rspec)
