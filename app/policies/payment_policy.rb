# frozen_string_literal: true

class PaymentPolicy < ApplicationPolicy
  # Admin, manager, and receptionist can list payments.
  def index?
    managing_staff?
  end

  # Admin, manager, and receptionist can view a payment.
  def show?
    managing_staff?
  end

  # Admin, manager, and receptionist can record payments.
  def create?
    managing_staff?
  end

  def new?
    create?
  end

  # Any managing staff can download a payment receipt.
  def receipt?
    managing_staff?
  end

  # Only admin and manager can access the daily report.
  def daily_report?
    admin? || manager?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.admin? || user.manager?
        scope.all
      else
        scope.joins(:booking).where(bookings: { hotel_id: user.hotel_id })
      end
    end
  end
end
