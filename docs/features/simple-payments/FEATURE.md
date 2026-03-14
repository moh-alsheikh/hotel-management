# Feature: simple-payments

**Status:** In Development
**Branch:** feature/simple-payments
**Created:** 2026-03-15
**Type:** New Feature
**Priority:** High

## Summary

Lightweight payment tracking system that records guest payments at any stage of their stay — no external gateway required.

## Payment Model

| Field | Type | Notes |
|-------|------|-------|
| `booking_id` | references | belongs to booking |
| `amount` | decimal(10,2) | payment amount |
| `payment_method` | enum | cash, credit_card, check, bank_transfer, deposit |
| `payment_date` | datetime | defaults to now |
| `received_by_id` | references | staff user (admin/receptionist) |
| `notes` | text | optional |
| `status` | enum | completed, refunded |

## Core Features

1. **Record Payments Anytime** — deposit, partial, full, at any stage of stay
2. **Outstanding Balance Tracking** — `total_amount - sum(completed payments)` displayed on booking page
3. **Payment History** — table on booking detail page
4. **Daily Cash Report** — grouped by payment method for manager reconciliation
5. **Refunds** — status flag + notes

## Acceptance Criteria

- [x] `Payment` model with all fields and validations
- [x] Migration adds `total_amount` to bookings (precision 10, scale 2)
- [x] Staff can add payment from booking detail page via modal (no page reload)
- [x] Outstanding balance displayed: Total / Paid / Balance
- [x] Payment history table on booking page
- [x] Daily cash report page accessible to managers/admins
- [x] RSpec model + request specs with FactoryBot
- [x] Turbo Frame updates balance without full page reload
- [x] Modal popup for payment form (Stimulus modal controller)

## Assigned Agents

| Agent | Role |
|-------|------|
| `rails-developer` | Model, migrations, controllers, service objects |
| `frontend-rails-engineer` | Views, Stimulus controllers, Turbo Frames |
| `payments-specialist` | Domain logic, validation rules |
| `qa-engineer` | RSpec specs, system tests |

## Technical Notes

- No external gateway — simple records only
- Decimal precision: 10, scale: 2
- Validation: warn (not block) if payment exceeds outstanding balance
- `total_amount` on booking = room rate × nights (extendable later for extras)

## Files Created

- `db/migrate/*_create_payments.rb`
- `db/migrate/*_add_total_amount_to_bookings.rb`
- `app/models/payment.rb`
- `app/controllers/payments_controller.rb`
- `app/policies/payment_policy.rb`
- `app/views/payments/_form.html.erb`
- `app/views/payments/_payment_row.html.erb`
- `app/views/payments/create.turbo_stream.erb`
- `app/views/payments/daily_report.html.erb`
- `app/views/bookings/_balance_summary.html.erb`
- `app/views/bookings/_payments_section.html.erb`
- `app/javascript/controllers/modal_controller.js`
- `spec/models/payment_spec.rb`
- `spec/requests/payments_spec.rb`
- `spec/factories/payments.rb`
