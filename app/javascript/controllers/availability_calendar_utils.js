/**
 * Utility helpers for the availability-calendar Stimulus controller.
 * Kept separate so the controller stays under 150 lines.
 */

/**
 * Return the ISO 8601 date string (YYYY-MM-DD) for a local Date object
 * without any UTC offset shift that toISOString() would introduce.
 *
 * @param {Date} date
 * @returns {string}
 */
export function toLocalDateString(date) {
  const year  = date.getFullYear()
  const month = String(date.getMonth() + 1).padStart(2, "0")
  const day   = String(date.getDate()).padStart(2, "0")
  return `${year}-${month}-${day}`
}

/**
 * Return the human-readable month + year label, e.g. "March 2026".
 *
 * @param {number} year
 * @param {number} month  0-indexed month
 * @returns {string}
 */
export function formatMonthLabel(year, month) {
  return new Date(year, month, 1).toLocaleDateString("en-US", {
    month: "long",
    year:  "numeric",
  })
}

/**
 * Build the ordered array of Date objects that populate a calendar grid.
 * The grid always starts on Sunday and ends on Saturday, padding the first
 * and last weeks with null sentinels for empty cells.
 *
 * @param {number} year
 * @param {number} month  0-indexed month
 * @returns {Array<Date|null>}
 */
export function buildCalendarDays(year, month) {
  const firstDay  = new Date(year, month, 1)
  const lastDay   = new Date(year, month + 1, 0)

  const days = []

  // Leading empty cells (Sunday = 0 … day-of-week of first day)
  for (let i = 0; i < firstDay.getDay(); i++) {
    days.push(null)
  }

  // Actual days of the month
  for (let d = 1; d <= lastDay.getDate(); d++) {
    days.push(new Date(year, month, d))
  }

  // Trailing empty cells to complete the final week row
  const remainder = days.length % 7
  if (remainder !== 0) {
    for (let i = 0; i < 7 - remainder; i++) {
      days.push(null)
    }
  }

  return days
}

/**
 * Return the Tailwind background + text CSS classes for a given availability
 * status string, falling back to a neutral style when the date has no data.
 *
 * @param {"available"|"partial"|"booked"|undefined} status
 * @returns {string}
 */
export function availabilityClasses(status) {
  const map = {
    available: "bg-green-100 text-green-800 hover:bg-green-200",
    partial:   "bg-amber-100 text-amber-800 hover:bg-amber-200",
    booked:    "bg-red-100   text-red-800   hover:bg-red-200   cursor-not-allowed",
  }
  return map[status] ?? "bg-gray-100 text-gray-600 hover:bg-gray-200"
}

/**
 * Return true when dateStr falls strictly between startStr and endStr
 * (exclusive of both endpoints, all in YYYY-MM-DD format).
 *
 * @param {string} dateStr
 * @param {string|null} startStr
 * @param {string|null} endStr
 * @returns {boolean}
 */
export function isBetween(dateStr, startStr, endStr) {
  if (!startStr || !endStr) return false
  return dateStr > startStr && dateStr < endStr
}
