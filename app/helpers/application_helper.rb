module ApplicationHelper
  def date_formater(date_data = nil, date_format = "%d/%m/%Y")
    return "" if !date_data.respond_to?(:to_date) || date_data.blank?

    if date_format.include?("%A") || date_format.include?("%a")
      day         = I18n.l(date_data, format: "%A")
      date_format = date_format.gsub("%A", day).gsub("%a", day)
    end

    date_data.strftime(date_format) rescue ""
  end

  def ransack_params
    return unless params[:q].present?

    params[:q].permit!
  end
end
