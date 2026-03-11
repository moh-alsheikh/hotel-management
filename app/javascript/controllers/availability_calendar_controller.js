import { Controller } from "@hotwired/stimulus"
import {
  toLocalDateString,
  formatMonthLabel,
  buildCalendarDays,
  availabilityClasses,
  isBetween,
} from "./availability_calendar_utils"

// Connects to data-controller="availability-calendar"
export default class extends Controller {
  static targets = ["form", "calendarGrid", "monthLabel"]
  static values  = { availabilityMap: { type: Object, default: {} } }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  connect() {
    const today = new Date()
    this.currentYear  = today.getFullYear()
    this.currentMonth = today.getMonth()   // 0-indexed

    // Selection state — populated incrementally via selectDate()
    this.checkInDate  = null
    this.checkOutDate = null

    // Seed from any pre-filled form values (e.g. after a search round-trip)
    this._seedFromForm()
    this.renderCalendar()
  }

  // ---------------------------------------------------------------------------
  // Navigation actions
  // ---------------------------------------------------------------------------

  prevMonth() {
    if (this.currentMonth === 0) {
      this.currentMonth = 11
      this.currentYear -= 1
    } else {
      this.currentMonth -= 1
    }
    this.renderCalendar()
  }

  nextMonth() {
    if (this.currentMonth === 11) {
      this.currentMonth = 0
      this.currentYear += 1
    } else {
      this.currentMonth += 1
    }
    this.renderCalendar()
  }

  // ---------------------------------------------------------------------------
  // Rendering
  // ---------------------------------------------------------------------------

  renderCalendar() {
    this.monthLabelTarget.textContent = formatMonthLabel(this.currentYear, this.currentMonth)

    const grid = this.calendarGridTarget
    grid.innerHTML = ""

    // Day-of-week header row
    const DAY_NAMES = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    DAY_NAMES.forEach(name => {
      const header = document.createElement("div")
      header.className = "py-1 text-xs font-semibold text-gray-500 uppercase tracking-wide"
      header.textContent = name
      grid.appendChild(header)
    })

    // Date cells
    const days = buildCalendarDays(this.currentYear, this.currentMonth)
    days.forEach(date => {
      const cell = document.createElement("div")

      if (!date) {
        // Empty padding cell
        cell.className = "rounded-md py-2"
        grid.appendChild(cell)
        return
      }

      const dateStr  = toLocalDateString(date)
      const status   = this.availabilityMapValue[dateStr]
      const isBooked = status === "booked"
      const isStart  = this.checkInDate  === dateStr
      const isEnd    = this.checkOutDate === dateStr
      const inRange  = isBetween(dateStr, this.checkInDate, this.checkOutDate)

      let classes = "rounded-md py-2 text-sm font-medium transition-colors duration-100 select-none "

      if (isStart || isEnd) {
        classes += "bg-indigo-600 text-white ring-2 ring-indigo-400 "
      } else if (inRange) {
        classes += "bg-indigo-100 text-indigo-800 "
      } else {
        classes += availabilityClasses(status) + " "
      }

      if (!isBooked) {
        classes += "cursor-pointer "
        cell.addEventListener("click", () => this.selectDate(dateStr))
      }

      cell.className = classes.trimEnd()
      cell.textContent = date.getDate()
      cell.dataset.date = dateStr
      cell.setAttribute("role", "button")
      cell.setAttribute("aria-label", `${dateStr}${status ? ", " + status : ""}`)
      if (isBooked) cell.setAttribute("aria-disabled", "true")

      grid.appendChild(cell)
    })
  }

  // ---------------------------------------------------------------------------
  // Date selection
  // ---------------------------------------------------------------------------

  selectDate(dateStr) {
    // First click → check-in; second click (must be after check-in) → check-out.
    // Any out-of-order or third click resets to a fresh check-in selection.
    if (!this.checkInDate || this.checkOutDate || dateStr <= this.checkInDate) {
      this.checkInDate  = dateStr
      this.checkOutDate = null
    } else {
      this.checkOutDate = dateStr
    }

    this._syncFormInputs()
    this.renderCalendar()

    // Auto-submit once both dates are chosen
    if (this.checkInDate && this.checkOutDate) {
      this.formTarget.requestSubmit()
    }
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  _syncFormInputs() {
    const checkInInput  = this.formTarget.querySelector("[name='check_in']")
    const checkOutInput = this.formTarget.querySelector("[name='check_out']")
    if (checkInInput)  checkInInput.value  = this.checkInDate  ?? ""
    if (checkOutInput) checkOutInput.value = this.checkOutDate ?? ""
  }

  _seedFromForm() {
    const checkInInput  = this.formTarget.querySelector("[name='check_in']")
    const checkOutInput = this.formTarget.querySelector("[name='check_out']")
    this.checkInDate  = checkInInput?.value  || null
    this.checkOutDate = checkOutInput?.value || null
  }
}
