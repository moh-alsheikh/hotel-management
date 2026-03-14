# frozen_string_literal: true

require "prawn"
require "prawn/table"

# Generates a customer-facing payment receipt PDF.
#
# Usage:
#   pdf = PaymentReceiptPdf.new(payment:, booking:, hotel:)
#   send_data pdf.render, filename: "receipt_payment_#{payment.id}.pdf", type: "application/pdf"
#
class PaymentReceiptPdf
  BRAND_COLOR  = "4338CA"  # indigo-700
  LIGHT_BG     = "EEF2FF"  # indigo-50
  REFUND_COLOR = "B91C1C"  # red-700
  REFUND_BG    = "FEF2F2"  # red-50
  TEXT_COLOR   = "111827"  # gray-900
  MUTED_COLOR  = "6B7280"  # gray-500
  BORDER_COLOR = "E5E7EB"  # gray-200

  def initialize(payment:, booking:, hotel:)
    @payment = payment
    @booking = booking
    @hotel   = hotel
    @guest   = booking.guest
    @refund  = payment.status_refunded?
  end

  def render
    Prawn::Document.new(page_size: "A4", margin: [ 50, 50, 50, 50 ]) do |pdf|
      build(pdf)
    end.render
  end

  private

  def build(pdf)
    hotel_header(pdf)
    receipt_title(pdf)
    divider(pdf)
    guest_and_booking_info(pdf)
    divider(pdf)
    payment_details(pdf)
    balance_summary(pdf)
    thank_you(pdf)
    footer(pdf)
  end

  # ── Hotel header ─────────────────────────────────────────────────────────────

  def hotel_header(pdf)
    pdf.fill_color BRAND_COLOR
    pdf.text @hotel.name, size: 20, style: :bold
    pdf.fill_color MUTED_COLOR
    pdf.text @hotel.address.to_s,  size: 9 if @hotel.address.present?
    pdf.text @hotel.phone.to_s,    size: 9 if @hotel.phone.present?
    pdf.text @hotel.email.to_s,    size: 9 if @hotel.email.present?
    pdf.fill_color TEXT_COLOR
    pdf.move_down 18
  end

  # ── Receipt title ─────────────────────────────────────────────────────────────

  def receipt_title(pdf)
    title       = @refund ? "REFUND RECEIPT" : "PAYMENT RECEIPT"
    title_color = @refund ? REFUND_COLOR : BRAND_COLOR
    bg_color    = @refund ? REFUND_BG : LIGHT_BG

    pdf.fill_color bg_color
    pdf.fill_rectangle [ pdf.bounds.left, pdf.cursor ], pdf.bounds.width, 44
    pdf.fill_color title_color
    pdf.text_box title,
                 at: [ 14, pdf.cursor - 10 ],
                 size: 15, style: :bold, width: 300
    pdf.fill_color MUTED_COLOR
    pdf.text_box "Receipt ##{@payment.id}",
                 at: [ pdf.bounds.width - 140, pdf.cursor - 10 ],
                 size: 9, width: 130, align: :right
    pdf.fill_color MUTED_COLOR
    pdf.text_box @payment.payment_date.strftime("%B %d, %Y at %H:%M"),
                 at: [ pdf.bounds.width - 140, pdf.cursor - 22 ],
                 size: 9, width: 130, align: :right

    pdf.fill_color TEXT_COLOR
    pdf.move_down 52
  end

  # ── Guest & Booking info ──────────────────────────────────────────────────────

  def guest_and_booking_info(pdf)
    # Two-column layout
    col = pdf.bounds.width / 2 - 10

    y = pdf.cursor

    # Left: Guest
    pdf.bounding_box([ 0, y ], width: col) do
      label(pdf, "GUEST")
      pdf.fill_color TEXT_COLOR
      pdf.text @guest.full_name, size: 10, style: :bold
      pdf.fill_color MUTED_COLOR
      pdf.text @guest.email.to_s,    size: 9 if @guest.email.present?
      pdf.text @guest.phone.to_s,    size: 9 if @guest.phone.present?
    end

    # Right: Booking
    pdf.bounding_box([ col + 20, y ], width: col) do
      label(pdf, "BOOKING")
      pdf.fill_color TEXT_COLOR
      pdf.text "Booking ##{@booking.id}", size: 10, style: :bold
      pdf.fill_color MUTED_COLOR
      pdf.text "Room #{@booking.room.number} (#{@booking.room.room_type.to_s.humanize})", size: 9
      pdf.text "#{@booking.check_in.strftime("%b %d")} – #{@booking.check_out.strftime("%b %d, %Y")}", size: 9
      pdf.text "#{@booking.nights} night#{"s" if @booking.nights != 1}", size: 9
    end

    pdf.move_down 28
  end

  # ── Payment details table ────────────────────────────────────────────────────

  def payment_details(pdf)
    label(pdf, @refund ? "REFUND DETAILS" : "PAYMENT DETAILS")

    rows = [
      [ "Date",        @payment.payment_date.strftime("%B %d, %Y at %H:%M") ],
      [ "Method",      @payment.payment_method.humanize.gsub("_", " ")      ],
      [ "Status",      @payment.status.humanize                              ],
      [ "Received By", @payment.received_by&.full_name || "—"               ],
      [ "Notes",       @payment.notes.presence || "—"                       ]
    ]

    col_w = [ 120, pdf.bounds.width - 120 ]

    pdf.table(rows, column_widths: col_w) do |t|
      t.cells.border_width  = 0.5
      t.cells.border_color  = BORDER_COLOR
      t.cells.padding       = [ 6, 8, 6, 8 ]
      t.cells.size          = 9
      t.column(0).font_style       = :bold
      t.column(0).background_color = "F9FAFB"
      t.column(0).text_color       = MUTED_COLOR
      (0...rows.size).each do |i|
        t.row(i).background_color = i.odd? ? "FFFFFF" : "F9FAFB"
      end
    end

    pdf.move_down 18
  end

  # ── Balance summary ──────────────────────────────────────────────────────────

  def balance_summary(pdf)
    label(pdf, "ACCOUNT SUMMARY")

    total   = @booking.effective_total
    paid    = @booking.amount_paid
    balance = @booking.outstanding_balance

    rows = [
      [ "Room Total",   format_currency(total)                          ],
      [ "Total Paid",   format_currency(paid)                           ],
      [ "Balance Due",  balance <= 0 ? "Paid in Full" : format_currency(balance) ]
    ]

    col_w = [ 120, pdf.bounds.width - 120 ]

    pdf.table(rows, column_widths: col_w) do |t|
      t.cells.border_width  = 0.5
      t.cells.border_color  = BORDER_COLOR
      t.cells.padding       = [ 6, 8, 6, 8 ]
      t.cells.size          = 9
      t.column(0).font_style       = :bold
      t.column(0).background_color = "F9FAFB"
      t.column(0).text_color       = MUTED_COLOR

      # Highlight balance row
      balance_row_color = balance <= 0 ? "DCFCE7" : "FEF2F2"
      balance_text_color = balance <= 0 ? "15803D" : REFUND_COLOR
      t.row(2).background_color = balance_row_color
      t.row(2).text_color       = balance_text_color
      t.row(2).font_style       = :bold
    end

    pdf.move_down 22
  end

  # ── Thank you note ───────────────────────────────────────────────────────────

  def thank_you(pdf)
    msg = @refund ? "Your refund has been processed. We apologise for any inconvenience." \
                  : "Thank you for your payment. We hope you enjoy your stay!"
    pdf.fill_color MUTED_COLOR
    pdf.text msg, size: 9, align: :center, style: :italic
    pdf.move_down 6
  end

  # ── Footer ───────────────────────────────────────────────────────────────────

  def footer(pdf)
    pdf.repeat(:all) do
      pdf.bounding_box([ pdf.bounds.left, pdf.bounds.bottom + 22 ], width: pdf.bounds.width) do
        pdf.stroke_color BORDER_COLOR
        pdf.stroke_horizontal_rule
        pdf.move_down 4
        pdf.fill_color MUTED_COLOR
        pdf.text "#{@hotel.name} · Generated #{Time.current.strftime("%B %d, %Y at %H:%M")}",
                 size: 7, align: :center
      end
    end
  end

  # ── Helpers ──────────────────────────────────────────────────────────────────

  def label(pdf, text)
    pdf.fill_color MUTED_COLOR
    pdf.text text, size: 7, style: :bold, character_spacing: 0.8
    pdf.move_down 4
    pdf.fill_color TEXT_COLOR
  end

  def divider(pdf)
    pdf.stroke_color BORDER_COLOR
    pdf.stroke_horizontal_rule
    pdf.move_down 14
  end

  def format_currency(amount)
    "$#{"%.2f" % amount.to_f}"
  end
end
