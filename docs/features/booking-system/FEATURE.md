# Feature: booking-system

**Type:** New Feature
**Priority:** High
**Status:** In Development
**Branch:** feature/booking-system
**Created:** 2026-03-11

---

## Description

Build a complete booking system for the hotel management app covering:

### Core Features
1. **Availability Calendar** — visual calendar, date range selection, real-time availability, room type filtering
2. **Booking Creation Flow** — search by dates, select room, guest info (new/returning), special requests, confirmation page
3. **Booking Management** — filter by date/status/guest, edit, cancel, check-in/out, booking history per guest
4. **Booking Status Workflow** — pending → confirmed → checked-in → checked-out / cancelled / no-show
5. **Business Rules** — min stay, max guests/room, check-in 2 PM / check-out 11 AM, 24h cancellation policy, 50% deposit for stays > 7 days

### User Stories
- As a guest, I want to check room availability online
- As a receptionist, I want to create bookings quickly
- As a manager, I want to see booking patterns
- As a guest, I want to receive confirmation emails
- As a receptionist, I want to check-in/out guests easily

### Technical Requirements
- Hotwire/Turbo for real-time availability updates
- Background jobs (Solid Queue) for confirmation emails
- Database transactions to prevent double-booking
- Search/filter functionality
- PDF invoice generation (optional stretch goal)

---

## Team
- **Product breakdown:** product-manager
- **Backend:** rails-developer
- **Frontend:** frontend-rails-engineer
- **Notifications:** notifications-specialist
- **Testing:** qa-engineer
- **Architecture:** solution-architect
