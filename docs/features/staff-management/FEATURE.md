# Feature: staff-management

**Type:** New Feature
**Priority:** High (blocks other work)
**Status:** In Development
**Created:** 2026-03-13
**Branch:** feature/staff-management

---

## Description

Implement a roles & permissions system for hotel staff. Define distinct roles (Admin, Manager, Receptionist, Housekeeping) with scoped access control throughout the application.

## Scope: Roles & Permissions

### Roles
- **Admin** — Full access: manage staff, hotel settings, all reports, billing
- **Manager** — Manage bookings, view reports, manage rooms, assign housekeeping tasks
- **Receptionist** — Create/manage bookings, check-in/out guests, view room availability
- **Housekeeping** — View assigned rooms, update room cleaning status

### Access Control
- Role-based authorization on all controllers and views
- UI elements hidden/shown based on role
- Pundit policy layer (fits Rails 8 conventions)
- Assign roles to staff users on creation/edit

### User Stories
- As an admin, I want to assign roles to staff members
- As a manager, I want to manage bookings without accessing billing settings
- As a receptionist, I want to check guests in/out without accessing admin settings
- As a housekeeper, I want to see only the rooms assigned to me

## Technical Notes
- Extend `User` model with a `role` enum
- Use Pundit for policy-based authorization
- Add role checks to existing controllers (bookings, rooms, guests)
- Seed default roles in `db/seeds.rb`
