# frozen_string_literal: true

class PaymentsController < ApplicationController
  before_action :set_booking, only: [:create, :receipt]
  before_action :set_payment, only: [:receipt]

  # POST /bookings/:booking_id/payments
  def create
    @payment = @booking.payments.build(payment_params)
    @payment.received_by = current_user
    authorize @payment

    # Overpayment check — warn but allow.
    # If the amount exceeds the outstanding balance, attach a flash warning
    # but proceed to save so staff can intentionally record overpayments.
    if overpayment?(@payment)
      flash.now[:warning] = "Warning: this payment exceeds the outstanding balance. " \
                            "Overpayment of #{helpers.number_to_currency(overpayment_amount(@payment))} will be recorded."
    end

    if @payment.save
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to @booking, notice: "Payment of #{helpers.number_to_currency(@payment.amount)} recorded." }
      end
    else
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "payment_form",
            partial: "payments/form",
            locals: { booking: @booking, payment: @payment }
          )
        end
        format.html { redirect_to @booking, alert: @payment.errors.full_messages.to_sentence }
      end
    end
  end

  # GET /bookings/:booking_id/payments/:id/receipt
  def receipt
    authorize @payment, :receipt?
    pdf = PaymentReceiptPdf.new(payment: @payment, booking: @booking, hotel: @booking.hotel)
    filename = "receipt_payment_#{@payment.id}.pdf"
    send_data pdf.render, filename: filename, type: "application/pdf", disposition: "attachment"
  end

  # GET /payments/daily_report
  def daily_report
    authorize Payment.new, :daily_report?

    @date = params[:date].present? ? Date.parse(params[:date]) : Date.today

    # Base scope for display (ordered, eager-loaded).
    @payments = policy_scope(Payment)
                  .for_date(@date)
                  .includes(:received_by, booking: :guest)
                  .recent

    # Base scope for aggregation — no ORDER BY to satisfy PostgreSQL GROUP BY rules.
    aggregation_scope = policy_scope(Payment)
                          .for_date(@date)
                          .completed
                          .reorder(nil)

    @payments_by_method = @payments.completed.group_by(&:payment_method)
    @total_by_method    = aggregation_scope.group(:payment_method).sum(:amount)
    @grand_total        = aggregation_scope.sum(:amount)

    respond_to do |format|
      format.html
      format.pdf do
        pdf = DailyPaymentReportPdf.new(
          date:               @date,
          payments:           @payments,
          payments_by_method: @payments_by_method,
          total_by_method:    @total_by_method,
          grand_total:        @grand_total
        )
        filename = "daily_payment_report_#{@date.strftime("%Y-%m-%d")}.pdf"
        send_data pdf.render, filename: filename, type: "application/pdf", disposition: "attachment"
      end
    end
  end

  private

  def set_booking
    @booking = Booking.find(params[:booking_id])
  end

  def set_payment
    @payment = @booking.payments.find(params[:id])
  end

  def payment_params
    params.require(:payment).permit(:amount, :payment_method, :payment_date, :notes, :status)
  end

  # Returns true if the payment amount would exceed the outstanding balance.
  def overpayment?(payment)
    return false if @booking.total_amount.nil?

    payment.amount.to_d > @booking.outstanding_balance
  end

  # Returns the overpayment amount (how much exceeds the balance).
  def overpayment_amount(payment)
    payment.amount.to_d - @booking.outstanding_balance
  end
end
