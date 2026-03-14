# frozen_string_literal: true

require "prawn"
require "prawn/table"

# Generates a full booking statement PDF for the customer.
# Shows all payments and refunds for a booking with a running balance.
#
class BookingStatementPdf
  BRAND_COLOR  = "4338CA"
  LIGHT_BG     = "EEF2FF"
  TEXT_COLOR   = "111827"
  MUTED_COLOR  = "6B7280"
  BORDER_COLOR = "E5E7EB"
  GREEN_COLOR  = "15803D"
  GREEN_BG     = "DCFCE7"
  RED_COLOR    = "B91C1C"
  RED_BG       = "FEF2F2"
  ALT_ROW      = "F9FAFB"

  def initialize(booking:, hotel:)
    @booking  = booking
    @hotel    = hotel
    @guest    = booking.guest
    @payments = booking.payments.order(payment_date: :asc)
  end

  def render
    Prawn::Document.new(page_size: "A4", margin: [ 50, 50, 50, 50 ]) do |pdf|
      build(pdf)
    end.render
  end

  private

  def build(pdf)
    hotel_header(pdf)
    statement_title(pdf)
    divider(pdf)
    booking_and_guest_info(pdf)
    divider(pdf)
    charges_section(pdf)
    payments_table(pdf)
    balance_footer(pdf)
    thank_you(pdf)
    page_footer(pdf)
  end

  # ── Hotel header ─────────────────────────────────────────────────────────────

  def hotel_header(pdf)
    pdf.fill_color BRAND_COLOR
    pdf.text @hotel.name, size: 20, style: :bold
    pdf.fill_color MUTED_COLOR
    pdf.text @hotel.address.to_s, size: 9 if @hotel.address.present?
    pdf.text @hotel.phone.to_s,   size: 9 if @hotel.phone.present?
    pdf.text @hotel.email.to_s,   size: 9 if @hotel.email.present?
    pdf.fill_color TEXT_COLOR
    pdf.move_down 18
  end

  # ── Statement title ───────────────────────────────────────────────────────────

  def statement_title(pdf)
    pdf.fill_color LIGHT_BG
    pdf.fill_rectangle [ pdf.bounds.left, pdf.cursor ], pdf.bounds.width, 44
    pdf.fill_color BRAND_COLOR
    pdf.text_box "BOOKING STATEMENT",
                 at: [ 14, pdf.cursor - 10 ], size: 15, style: :bold, width: 300
    pdf.fill_color MUTED_COLOR
    pdf.text_box "Booking ##{@booking.id}",
                 at: [ pdf.bounds.width - 150, pdf.cursor - 10 ],
                 size: 9, width: 140, align: :right
    pdf.text_box "Issued #{Date.current.strftime("%B %d, %Y")}",
                 at: [ pdf.bounds.width - 150, pdf.cursor - 22 ],
                 size: 9, width: 140, align: :right
    pdf.fill_color TEXT_COLOR
    pdf.move_down 52
  end

  # ── Booking & Guest side-by-side ─────────────────────────────────────────────

  def booking_and_guest_info(pdf)
    col = pdf.bounds.width / 2 - 10
    y   = pdf.cursor

    pdf.bounding_box([ 0, y ], width: col) do
      label(pdf, "GUEST")
      pdf.fill_color TEXT_COLOR
      pdf.text @guest.full_name, size: 10, style: :bold
      pdf.fill_color MUTED_COLOR
      pdf.text @guest.email.to_s, size: 9 if @guest.email.present?
      pdf.text @guest.phone.to_s, size: 9 if @guest.phone.present?
    end

    pdf.bounding_box([ col + 20, y ], width: col) do
      label(pdf, "STAY DETAILS")
      pdf.fill_color TEXT_COLOR
      pdf.text "Room #{@booking.room.number} — #{@booking.room.room_type.to_s.humanize}", size: 10, style: :bold
      pdf.fill_color MUTED_COLOR
      pdf.text "#{@booking.check_in.strftime("%b %d, %Y")} to #{@booking.check_out.strftime("%b %d, %Y")}", size: 9
      pdf.text "#{@booking.nights} night#{"s" if @booking.nights != 1}  ·  $#{fmt(@booking.room.price_per_night)} / night", size: 9
      pdf.text "Status: #{@booking.status.humanize}", size: 9
    end

    pdf.move_down 30
  end

  # ── Charges section ───────────────────────────────────────────────────────────

  def charges_section(pdf)
    label(pdf, "CHARGES")

    rows = [
      [ "Room charge",
        "#{@booking.nights} night#{"s" if @booking.nights != 1} × $#{fmt(@booking.room.price_per_night)}",
        fmt_currency(@booking.effective_total) ]
    ]

    col_w = [ pdf.bounds.width - 220, 140, 80 ]

    pdf.table(rows, column_widths: col_w) do |t|
      t.cells.border_width  = 0.5
      t.cells.border_color  = BORDER_COLOR
      t.cells.padding       = [ 6, 8, 6, 8 ]
      t.cells.size          = 9
      t.column(1).text_color = MUTED_COLOR
      t.column(2).align      = :right
      t.column(2).font_style = :bold
    end

    pdf.move_down 18
  end

  # ── Payments table ────────────────────────────────────────────────────────────

  def payments_table(pdf)
    label(pdf, "PAYMENTS & REFUNDS")

    if @payments.empty?
      pdf.fill_color MUTED_COLOR
      pdf.text "No payments recorded yet.", size: 9
      pdf.move_down 18
      return
    end

    header = [ "Date", "Method", "Reference", "Notes", "Status", "Amount" ]
    rows   = [ header ]

    @payments.each do |p|
      amount_str = p.status_refunded? ? "(#{fmt_currency(p.amount)})" : fmt_currency(p.amount)
      rows << [
        p.payment_date.strftime("%b %d, %Y\n%H:%M"),
        p.payment_method.humanize.gsub("_", " "),
        "##{p.id}",
        p.notes.presence || "—",
        p.status.humanize,
        amount_str
      ]
    end

    col_w = [ 72, 72, 45, 145, 58, 63 ]  # sums to 455 < 495

    pdf.table(rows, column_widths: col_w) do |t|
      # Header
      t.row(0).background_color = LIGHT_BG
      t.row(0).text_color       = BRAND_COLOR
      t.row(0).font_style       = :bold
      t.row(0).size             = 8

      # Data rows
      (1...rows.size).each do |i|
        t.row(i).background_color = i.odd? ? "FFFFFF" : ALT_ROW
        # Red amount for refunds
        if @payments[i - 1].status_refunded?
          t.row(i).text_color = RED_COLOR
        end
      end

      t.column(5).align      = :right
      t.column(5).font_style = :bold
      t.cells.border_width   = 0.5
      t.cells.border_color   = BORDER_COLOR
      t.cells.padding        = [ 5, 6, 5, 6 ]
      t.cells.size           = 9
    end

    pdf.move_down 18
  end

  # ── Balance footer ────────────────────────────────────────────────────────────

  def balance_footer(pdf)
    total   = @booking.effective_total
    paid    = @booking.amount_paid
    balance = @booking.outstanding_balance

    summary_rows = [
      [ "Total Charges",  fmt_currency(total) ],
      [ "Total Paid",     fmt_currency(paid)  ],
      [ balance <= 0 ? "Paid in Full" : "Balance Due",
        balance <= 0 ? fmt_currency(0) : fmt_currency(balance) ]
    ]

    col_w = [ pdf.bounds.width - 100, 100 ]

    pdf.table(summary_rows, column_widths: col_w) do |t|
      t.cells.border_width  = 0.5
      t.cells.border_color  = BORDER_COLOR
      t.cells.padding       = [ 6, 8, 6, 8 ]
      t.cells.size          = 9
      t.column(1).align     = :right
      t.column(1).font_style = :bold

      # Highlight balance row
      t.row(2).font_style       = :bold
      t.row(2).size             = 10
      if balance <= 0
        t.row(2).background_color = GREEN_BG
        t.row(2).text_color       = GREEN_COLOR
      else
        t.row(2).background_color = RED_BG
        t.row(2).text_color       = RED_COLOR
      end
    end

    pdf.move_down 20
  end

  # ── Thank you ─────────────────────────────────────────────────────────────────

  def thank_you(pdf)
    pdf.fill_color MUTED_COLOR
    pdf.text "Thank you for choosing #{@hotel.name}. We look forward to welcoming you.",
             size: 9, align: :center, style: :italic
  end

  # ── Page footer ───────────────────────────────────────────────────────────────

  def page_footer(pdf)
    pdf.repeat(:all) do
      pdf.bounding_box([ pdf.bounds.left, pdf.bounds.bottom + 22 ], width: pdf.bounds.width) do
        pdf.stroke_color BORDER_COLOR
        pdf.stroke_horizontal_rule
        pdf.move_down 4
        pdf.fill_color MUTED_COLOR
        pdf.text "#{@hotel.name} · Booking ##{@booking.id} · Generated #{Time.current.strftime("%B %d, %Y at %H:%M")}",
                 size: 7, align: :center
      end
    end
  end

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

  def fmt(amount)
    "%.2f" % amount.to_f
  end

  def fmt_currency(amount)
    "$#{"%.2f" % amount.to_f}"
  end
end
