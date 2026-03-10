import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["checkIn", "checkOut", "roomSelect", "nights", "total"]
  static values  = { pricePerNight: Number }

  connect() {
    this.updateNights()
  }

  datesChanged() {
    this.updateNights()
    this.updateTotal()
  }

  updateNights() {
    const checkIn  = new Date(this.checkInTarget.value)
    const checkOut = new Date(this.checkOutTarget.value)
    if (checkIn && checkOut && checkOut > checkIn) {
      const nights = Math.round((checkOut - checkIn) / (1000 * 60 * 60 * 24))
      if (this.hasNightsTarget)  this.nightsTarget.textContent  = `${nights} night${nights !== 1 ? "s" : ""}`
      if (this.hasTotalTarget)   this.totalTarget.textContent   = `$${(nights * this.pricePerNightValue).toFixed(2)}`
    }
  }

  updateTotal() {
    const selected = this.roomSelectTarget.selectedOptions[0]
    if (selected) {
      this.pricePerNightValue = parseFloat(selected.dataset.price || 0)
      this.updateNights()
    }
  }
}
