# frozen_string_literal: true

require "prawn"
require "prawn/table"

# Generates a PDF for the daily payment report.
#
# Usage:
#   pdf = DailyPaymentReportPdf.new(date:, payments:, payments_by_method:, total_by_method:, grand_total:)
#   send_data pdf.render, filename: "...", type: "application/pdf"
#
class DailyPaymentReportPdf
  BRAND_COLOR  = "4338CA"   # indigo-700
  HEADER_BG    = "EEF2FF"   # indigo-50
  ROW_ALT_BG   = "F9FAFB"   # gray-50
  TEXT_COLOR   = "111827"   # gray-900
  MUTED_COLOR  = "6B7280"   # gray-500
  GREEN_COLOR  = "15803D"   # green-700
  RED_COLOR    = "B91C1C"   # red-700

  def initialize(date:, payments:, payments_by_method:, total_by_method:, grand_total:)
    @date               = date
    @payments           = payments
    @payments_by_method = payments_by_method
    @total_by_method    = total_by_method
    @grand_total        = grand_total
  end

  def render
    Prawn::Document.new(page_size: "A4", margin: [ 36, 40, 36, 40 ]) do |pdf|
      build(pdf)
    end.render
  end

  private

  def build(pdf)
    header(pdf)
    summary_by_method(pdf)
    grand_total_banner(pdf)
    payments_table(pdf)
    footer(pdf)
  end

  # ── Header ───────────────────────────────────────────────────────────────────

  def header(pdf)
    pdf.fill_color BRAND_COLOR
    pdf.text "Daily Payment Report", size: 22, style: :bold
    pdf.fill_color MUTED_COLOR
    pdf.text @date.strftime("%A, %B %d, %Y"), size: 11
    pdf.fill_color TEXT_COLOR
    pdf.move_down 14
    pdf.stroke_color BRAND_COLOR
    pdf.stroke_horizontal_rule
    pdf.move_down 14
  end

  # ── Summary cards (one per payment method) ───────────────────────────────────

  def summary_by_method(pdf)
    pdf.fill_color MUTED_COLOR
    pdf.text "PAYMENT SUMMARY BY METHOD", size: 8, style: :bold, character_spacing: 1
    pdf.move_down 6

    methods = Payment.payment_methods.keys
    col_width = (pdf.bounds.width - (methods.size - 1) * 8) / methods.size

    method_boxes = methods.map do |method|
      total = @total_by_method[method] || 0
      count = (@payments_by_method[method] || []).size
      [ method.humanize.gsub("_", " ").upcase, format_currency(total), "#{count} payment#{"s" if count != 1}" ]
    end

    # Draw cards side-by-side
    x = pdf.bounds.absolute_left
    y = pdf.cursor

    methods.each_with_index do |method, i|
      label, total, count = method_boxes[i]
      card_x = x + i * (col_width + 8)

      pdf.bounding_box([ card_x - pdf.bounds.absolute_left, y ], width: col_width, height: 54) do
        pdf.fill_color HEADER_BG
        pdf.fill_rectangle [ pdf.bounds.left, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height
        pdf.fill_color BRAND_COLOR
        pdf.stroke_color BRAND_COLOR
        pdf.stroke_bounds

        pdf.fill_color MUTED_COLOR
        pdf.text_box label, at: [ 6, 46 ], size: 7, style: :bold, width: col_width - 12
        pdf.fill_color TEXT_COLOR
        pdf.text_box total, at: [ 6, 34 ], size: 13, style: :bold, width: col_width - 12
        pdf.fill_color MUTED_COLOR
        pdf.text_box count, at: [ 6, 17 ], size: 8, width: col_width - 12
      end
    end

    pdf.move_down 62
  end

  # ── Grand total ──────────────────────────────────────────────────────────────

  def grand_total_banner(pdf)
    pdf.fill_color BRAND_COLOR
    pdf.fill_rectangle [ pdf.bounds.left, pdf.cursor ], pdf.bounds.width, 32
    pdf.fill_color "FFFFFF"
    pdf.text_box "Total Collected",
                 at: [ 12, pdf.cursor - 8 ],
                 size: 11, style: :bold, width: 200
    pdf.text_box format_currency(@grand_total),
                 at: [ pdf.bounds.width - 120, pdf.cursor - 8 ],
                 size: 14, style: :bold, width: 110, align: :right
    pdf.fill_color TEXT_COLOR
    pdf.move_down 40
  end

  # ── Payments table ───────────────────────────────────────────────────────────

  def payments_table(pdf)
    if @payments.empty?
      pdf.fill_color MUTED_COLOR
      pdf.text "No payments recorded for this date.", size: 10, align: :center
      return
    end

    pdf.fill_color MUTED_COLOR
    pdf.text "PAYMENT DETAILS", size: 8, style: :bold, character_spacing: 1
    pdf.move_down 6

    rows = [ [ "Time", "Booking", "Guest", "Method", "Amount", "Status", "Received By" ] ]

    @payments.each do |p|
      rows << [
        p.payment_date.strftime("%H:%M"),
        "##{p.booking_id}",
        p.booking.guest.full_name,
        p.payment_method.humanize.gsub("_", " "),
        format_currency(p.amount),
        p.status.humanize,
        p.received_by&.full_name || "—"
      ]
    end

    col_widths = [ 42, 52, 115, 80, 65, 60, 101 ]  # sums to 515 ≈ A4 − margins

    pdf.table(rows, column_widths: col_widths) do |t|
      # Header row
      t.row(0).background_color = HEADER_BG
      t.row(0).text_color       = BRAND_COLOR
      t.row(0).font_style       = :bold
      t.row(0).size             = 8

      # Alternate row shading
      (1...rows.size).each do |i|
        t.row(i).background_color = i.odd? ? "FFFFFF" : ROW_ALT_BG
      end

      # Amount column — right-align
      t.column(4).align = :right

      # All cells
      t.cells.size    = 9
      t.cells.padding = [ 5, 6, 5, 6 ]
      t.cells.border_width = 0.5
      t.cells.border_color = "E5E7EB"
    end
  end

  # ── Footer ───────────────────────────────────────────────────────────────────

  def footer(pdf)
    pdf.repeat(:all) do
      pdf.bounding_box([ pdf.bounds.left, pdf.bounds.bottom + 20 ], width: pdf.bounds.width) do
        pdf.stroke_color "E5E7EB"
        pdf.stroke_horizontal_rule
        pdf.move_down 4
        pdf.fill_color MUTED_COLOR
        pdf.text "Generated #{Time.current.strftime("%B %d, %Y at %H:%M")} · Hotel Management",
                 size: 8, align: :center
      end
    end
  end

  def format_currency(amount)
    "$#{"%.2f" % amount.to_f}"
  end
end
