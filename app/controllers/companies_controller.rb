class CompaniesController < ApplicationController
  include Modules::Crudable
  include Modules::Exportable

  self.exported_filename = "Exported companies - #{Time.zone.now.strftime('%d-%m-%Y')}"
end
