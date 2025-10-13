# frozen_string_literal: true

# module Crudable extension
module Modules
  module Exportable
    extend ActiveSupport::Concern

    included do
      class_attribute :exported_filename
      class_attribute :export_template
      class_attribute :export_type
      class_attribute :resources_export

      self.export_template   = "shared/excel_templates/global"
      self.exported_filename = "Exported file - #{Time.zone.now.strftime('%d-%m-%Y')}"
      self.export_type       = :direct
      self.resources_export  = %w[export]
    end

    def export
      yield if block_given?

      export_data
      case export_type.to_s
      when "direct"
        direct_export
      else
        raise NotImplementedError, "Unknown export type: #{export_type}"
      end
    end

    private

    def direct_export
      respond_to do |format|
        format.xlsx { render xlsx: "global", template: export_template, filename: exported_filename }
        format.js
        format.any { redirect_to next_redirect_path }
      end
    end

    def export_data
      return yield if block_given?

      default_export_data
    end

    def load_resources(index_all = false)
      index_all = true if action_name.eql?("export")

      super
    end

    def default_export_data
      @items = Array(resources).map.with_index(1) do |resource, idx|
        item = { "No." => idx }
        resources.columns_hash.each do |attribute, column_detail|
          if attribute.eql?("custom_attributes")
            resource.send(attribute).each do |key, value|
              item[format_header(key, "text")] = value
            end
          else
            item[format_header(attribute, column_detail.type)] = resource.send(attribute)
          end
        end
        item
      end

      @headers = @items.first&.keys || default_headers
    end

    def default_headers
      [ "No." ] + model.new.attributes.keys.map { |attribute| format_header(attribute) }
    end

    def format_header(attribute, type = nil)
      header = attribute.to_s.gsub("_", " ").capitalize
      type ? "#{header} - #{type}" : header
    end
  end
end
