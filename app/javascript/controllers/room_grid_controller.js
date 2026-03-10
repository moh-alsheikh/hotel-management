import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["room", "filterBtn", "count"]
  static values  = { filter: { type: String, default: "all" } }

  connect() {
    this.applyFilter()
  }

  filter(event) {
    // Remove active class from all buttons
    this.filterBtnTargets.forEach(btn => {
      btn.classList.remove("bg-slate-700", "text-white")
      btn.classList.add("text-slate-600", "border", "border-slate-300")
    })
    // Add active class to clicked button
    event.currentTarget.classList.add("bg-slate-700", "text-white")
    event.currentTarget.classList.remove("text-slate-600", "border", "border-slate-300")

    this.filterValue = event.currentTarget.dataset.status
    this.applyFilter()
  }

  applyFilter() {
    this.roomTargets.forEach(room => {
      if (this.filterValue === "all" || room.dataset.status === this.filterValue) {
        room.classList.remove("hidden")
      } else {
        room.classList.add("hidden")
      }
    })
  }
}
