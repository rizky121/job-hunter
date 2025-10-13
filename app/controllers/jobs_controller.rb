class JobsController < ApplicationController
  include Modules::Crudable
  include Modules::Exportable

  self.exported_filename = "Exported jobs data - #{Time.zone.now.strftime('%d-%m-%Y')}"

  private

  def export_data
    %w[
      No. title company_name description salary_range search_google_link location posted_date
    ].map { |attribute| format_header(attribute) }
    @items = Array(resources).map.with_index(1) do |resource, idx|
      {
        "No. - integer" => idx,
        "Title - string" => resource.title,
        "Company name - string" => resource.company_name,
        "Description - text" => resource.description,
        "Salary range - string" => resource.salary_range,
        "Search google link - string" => resource.search_google_link,
        "Location - string" => resource.location,
        "Posted date - datetime" => resource.posted_date
      }
    end

    @headers = @items.first&.keys || default_headers
  end
end
