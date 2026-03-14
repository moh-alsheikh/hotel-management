# frozen_string_literal: true

class Payment < ApplicationRecord
  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  belongs_to :booking
  belongs_to :received_by, class_name: 'User'

  # ---------------------------------------------------------------------------
  # Enums
  # ---------------------------------------------------------------------------
  enum :payment_method, {
    cash:          'cash',
    credit_card:   'credit_card',
    check:         'check',
    bank_transfer: 'bank_transfer',
    deposit:       'deposit'
  }, prefix: true

  enum :status, {
    completed: 'completed',
    refunded:  'refunded'
  }, prefix: true

  # ---------------------------------------------------------------------------
  # Validations
  # ---------------------------------------------------------------------------
  validates :amount,         presence: true
  validates :payment_method, presence: true
  validates :status,         presence: true
  validates :payment_date,   presence: true

  validates :amount, numericality: { greater_than: 0 }, allow_nil: true

  # ---------------------------------------------------------------------------
  # Scopes
  # ---------------------------------------------------------------------------
  scope :completed, -> { where(status: 'completed') }
  # for_date uses Time.zone to correctly bracket a full UTC day,
  # ensuring timestamps stored in UTC are compared against the correct range.
  scope :for_date, ->(date) {
    start_time = Time.zone.local(date.year, date.month, date.day).beginning_of_day
    end_time   = start_time.end_of_day
    where(payment_date: start_time..end_time)
  }
  scope :today,   -> { for_date(Time.zone.today) }
  scope :recent,  -> { order(payment_date: :desc) }

  # ---------------------------------------------------------------------------
  # Callbacks
  # ---------------------------------------------------------------------------
  before_validation :set_default_payment_date

  private

  def set_default_payment_date
    self.payment_date ||= Time.current
  end
end
