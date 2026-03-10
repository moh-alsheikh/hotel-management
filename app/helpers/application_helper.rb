module ApplicationHelper
  def room_status_badge(status)
    colors = {
      'available'   => 'bg-green-100 text-green-800',
      'occupied'    => 'bg-red-100 text-red-800',
      'cleaning'    => 'bg-yellow-100 text-yellow-800',
      'maintenance' => 'bg-gray-100 text-gray-600'
    }
    css = colors.fetch(status.to_s, 'bg-gray-100 text-gray-600')
    content_tag(:span, status.to_s.humanize, class: "px-2 py-1 rounded-full text-xs font-medium #{css}")
  end

  def booking_status_badge(status)
    colors = {
      'pending'     => 'bg-yellow-100 text-yellow-800',
      'confirmed'   => 'bg-blue-100 text-blue-800',
      'checked_in'  => 'bg-green-100 text-green-800',
      'checked_out' => 'bg-gray-100 text-gray-600',
      'cancelled'   => 'bg-red-100 text-red-800'
    }
    css = colors.fetch(status.to_s, 'bg-gray-100 text-gray-600')
    content_tag(:span, status.to_s.humanize.gsub('_', ' '), class: "px-2 py-1 rounded-full text-xs font-medium #{css}")
  end

  def nav_link(name, path, icon: nil)
    active = current_page?(path) || request.path.start_with?(path.to_s)
    css = active ? 'bg-slate-700 text-white' : 'text-slate-300 hover:bg-slate-700 hover:text-white'
    link_to path, class: "group flex items-center px-3 py-2 text-sm font-medium rounded-md #{css}" do
      name
    end
  end

  def room_grid_card_class(room)
    {
      'available'   => 'bg-green-50 border-green-300 hover:bg-green-100',
      'occupied'    => 'bg-red-50 border-red-300 hover:bg-red-100',
      'cleaning'    => 'bg-yellow-50 border-yellow-300 hover:bg-yellow-100',
      'maintenance' => 'bg-gray-100 border-gray-300 hover:bg-gray-200'
    }[room.status.to_s] || 'bg-white border-gray-200'
  end
end
