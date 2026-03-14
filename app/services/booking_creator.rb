# frozen_string_literal: true

# BookingCreator encapsulates the full orchestration sequence for creating a
# confirmed booking. It intentionally lives outside the model and controller so
# that each layer stays focused on its own responsibility:
#
#   - Booking model  → persistence, validations, domain rules
#   - Controller     → HTTP concerns, authorization, redirect/render
#   - BookingCreator → business workflow: build → price → deposit → save →
#                      transition → notify
#
# Public contract (from ADR):
#
#   BookingCreator.call(params:, hotel:, current_user:)
#   => { success: Boolean, booking: Booking }
#
# The controller reads result[:success] to decide whether to redirect or
# re-render the form. When success is false, result[:booking].errors holds
# the ActiveModel validation messages that the view can display normally.
#
# Usage example:
#
#   result = BookingCreator.call(
#     params:       booking_params,
#     hotel:        current_hotel,
#     current_user: current_user
#   )
#
#   if result[:success]
#     redirect_to result[:booking], notice: "Booking confirmed."
#   else
#     @booking = result[:booking]   # carries .errors for the view
#     render :new, status: :unprocessable_content
#   end
#
class BookingCreator
  # Deposit threshold: bookings longer than this many nights require a deposit.
  DEPOSIT_THRESHOLD_NIGHTS = 7

  # Deposit rate: fraction of total_price charged as upfront deposit.
  DEPOSIT_RATE = 0.5

  # ---------------------------------------------------------------------------
  # Class interface
  # ---------------------------------------------------------------------------

  # Convenience class method so callers never need to instantiate directly.
  #
  # @param params [ActionController::Parameters, Hash]
  #   Permitted booking params (room_id, guest_id, check_in, check_out,
  #   guests_count, special_requests). Must NOT include :status — status is
  #   controlled internally by this service to prevent privilege escalation
  #   through the form.
  #
  # @param hotel [Hotel]
  #   The hotel scoping this booking. Used both to associate the record and
  #   to satisfy hotel_consistency validation on the Booking model.
  #
  # @param current_user [User]
  #   The authenticated user initiating the booking. Reserved for audit
  #   logging and future policy checks (e.g. recording who created the
  #   booking). Not persisted to the bookings table by this skeleton but
  #   passed through so callers can use it without changing the signature.
  #
  # @return [Hash] { success: Boolean, booking: Booking }
  #
  def self.call(params:, hotel:, current_user:)
    new(params: params, hotel: hotel, current_user: current_user).call
  end

  # ---------------------------------------------------------------------------
  # Initializer
  # ---------------------------------------------------------------------------

  # @param params [ActionController::Parameters, Hash] — see .call above
  # @param hotel [Hotel]                               — see .call above
  # @param current_user [User]                         — see .call above
  #
  def initialize(params:, hotel:, current_user:)
    @params       = params
    @hotel        = hotel
    @current_user = current_user
  end

  # ---------------------------------------------------------------------------
  # Instance call — orchestration sequence
  # ---------------------------------------------------------------------------

  # Runs the 7-step creation workflow and returns the result hash.
  #
  # Steps are intentionally sequential and each one depends on the previous,
  # so they must not be reordered.
  #
  # @return [Hash] { success: Boolean, booking: Booking }
  #
  def call
    # Step 1 — Build a Booking record in :pending status.
    #
    # We start in pending (not confirmed) so that a booking which fails
    # mid-workflow (e.g. payment failure in a future step) is never left in a
    # confirmed state. :confirmed is granted explicitly in step 5 only after
    # the record is successfully persisted.
    booking = build_booking

    # Step 2 — Calculate total_price before save.
    #
    # The Booking model has a before_create callback (calculate_total_price)
    # that also sets total_price. We calculate here independently because
    # step 3 needs total_price to compute deposit_amount, and callbacks run
    # after validations — so total_price would be nil at the point we need it
    # for deposit logic.
    n = nights(booking)
    booking.total_price = booking.room&.price_per_night.to_f * n

    # Step 3 — Apply deposit rules for long stays.
    #
    # Delegated to the private #calculate_deposit helper to keep this method
    # readable and to allow independent unit testing of the deposit logic.
    calculate_deposit(booking)

    # Step 4 — Attempt to persist the booking.
    #
    # booking.save runs all model validations and the before_create callback.
    # On failure we return immediately so the controller can re-render the form.
    return { success: false, booking: booking } unless booking.save

    # Step 5 — Transition status from :pending to :confirmed.
    #
    # Only reached when save succeeded. Uses the enum bang method which raises
    # on unexpected failure rather than silently returning false.
    booking.status_confirmed!

    # Step 6 — Enqueue the confirmation job.
    #
    # Runs asynchronously via Solid Queue. Passes booking.id (not the object)
    # so Active Job serializes safely and the worker can reload a fresh record.
    BookingConfirmationJob.perform_later(booking.id)

    # Step 7 — Return success result.
    { success: true, booking: booking }
  rescue => e
    Rails.logger.error "BookingCreator failed: #{e.message}"
    { success: false, booking: booking }
  end

  # ---------------------------------------------------------------------------
  # Private helpers
  # ---------------------------------------------------------------------------

  private

  # Builds (does not save) a Booking associated with @hotel in :pending status.
  #
  # Merges @params so the room_id, guest_id, check_in, check_out, guests_count,
  # and special_requests provided by the form are assigned to the record.
  #
  # Status is forced to :pending here regardless of what @params might contain.
  # This is intentional: :status is permitted in booking_params for other
  # controller actions (update, cancel) but must never be accepted from user
  # input during creation — the service owns the status lifecycle.
  #
  # @return [Booking] unsaved, in :pending status
  #
  def build_booking
    Booking.new(
      @params.merge(hotel: @hotel, status: :pending)
    )
  end

  # Applies deposit requirements to a booking that already has total_price set.
  #
  # Must be called AFTER total_price is assigned (step 2) because deposit_amount
  # is derived from it. Calling it before will produce a nil deposit_amount.
  #
  # Business rule (from ADR):
  #   nights > DEPOSIT_THRESHOLD_NIGHTS (7)
  #     => deposit_required = true
  #     => deposit_amount   = total_price * DEPOSIT_RATE (50%)
  #
  # No deposit is applied for stays of 7 nights or fewer; the booking fields
  # are left at their database defaults (false / nil) so no explicit reset is
  # needed on short stays.
  #
  # @param booking [Booking] a booking with total_price already assigned
  # @return [void] mutates booking in place; does not save
  #
  def calculate_deposit(booking)
    return unless nights(booking) > DEPOSIT_THRESHOLD_NIGHTS

    booking.deposit_required = true
    booking.deposit_amount   = booking.total_price * DEPOSIT_RATE
  end

  # Returns the integer number of nights for a booking.
  #
  # Returns 0 if either date is missing, which prevents a NoMethodError when
  # check_in or check_out is nil (e.g. user submitted an incomplete form).
  # Step 2 will then produce a total_price of 0.0, and model validations in
  # step 4 will catch the missing dates and populate booking.errors correctly.
  #
  # @param booking [Booking]
  # @return [Integer] number of nights (>= 0)
  #
  def nights(booking)
    return 0 unless booking.check_in && booking.check_out

    (booking.check_out - booking.check_in).to_i
  end
end
