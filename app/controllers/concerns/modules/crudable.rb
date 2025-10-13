# frozen_string_literal: true

module Modules
  module Crudable
    extend ActiveSupport::Concern

    included do
      NAMESPACED_RESOURCES = %w[Booking Booking::Property Tenant Admin].freeze
      RESOURCE_ACTION      = %w[new show create edit update destroy].freeze
      RESOURCES_ACTION     = %w[index export].freeze

      class_attribute :additional_parameters
      class_attribute :init_relations
      class_attribute :index_all_records
      class_attribute :model_resource
      class_attribute :order_field
      class_attribute :order_direction
      class_attribute :redirect_path
      class_attribute :render_action
      class_attribute :skip_render_html
      class_attribute :resource_action
      class_attribute :resources_action
      class_attribute :resource_loads
      class_attribute :resources_query
      class_attribute :scoped_routes
      class_attribute :flash_messages
      class_attribute :local_variable_turbo_streams
      class_attribute :custom_turbo_stream_target_name

      self.additional_parameters = []
      self.init_relations        = { has_one: [], has_many: [] }
      self.index_all_records     = false
      self.order_field           = :created_at
      self.order_direction       = :desc
      self.resource_action       = RESOURCE_ACTION.dup
      self.resources_action      = RESOURCES_ACTION.dup
      self.resource_loads        = {}
      self.resources_query       = {}
      self.redirect_path         = nil
      self.render_action       ||= :new
      self.skip_render_html      = false
      self.scoped_routes         = false
      self.flash_messages        = {
        create: "Data berhasil dibuat.",
        update: "Data berhasil diubah.",
        destroy: "Data berhasil dihapus."
      }
      self.local_variable_turbo_streams    = {}
      self.custom_turbo_stream_target_name = nil

      before_action :turbo_frame_request_format
      before_action :get_resource
    end

    def index
      yield if block_given?

      respond_to do |format|
        format.html
        format.json { render json: resources, status: 200 }
        format.js
        format.turbo_stream do
          render turbo_stream: turbo_stream.update("#{model.name.pluralize}::Index",
                 partial: "#{partial_name}/partials/#{resources_name}",
                 locals: { resources: resources }.merge(local_variable_turbo_streams))
        end
      end
    end

    def new
      yield if block_given?
      initialize_relations

      respond_to do |format|
        format.html
        format.json { render json: resource, status: 200 }
        format.js
        format.turbo_stream do
          render turbo_stream: turbo_stream.update("#{turbo_stream_target_name}::Form",
                 partial: "#{partial_name}/partials/form",
                 locals: { resource: resource }.merge(local_variable_turbo_streams))
        end
      end
    end

    def create
      yield if block_given?

      respond_to do |format|
        if resource.save
          set_flash_message(:notice, "global.notice.data_created")
          format.html { redirect_to next_redirect_path and return }
          format.json { render json: resource, status: 201 }
        else
          message         = resource&.errors&.full_messages&.join(", ")
          flash[:alert] ||= message.present? ? message : t("global.alert.data_create_failed")
          data_collection if defined?(data_collection)
          default_form_value if defined?(default_form_value)
          if skip_render_html
            format.html { redirect_to next_redirect_path and return }
          else
            format.html { render render_action, status: 422 }
          end
          format.json { render error: message, status: 422 }
        end
        format.js
        format.turbo_stream do
          if resource.errors.present?
            render turbo_stream: turbo_stream.update("flash-message", partial: "shared/global/redirect_to")
          else
            render turbo_stream: [
              turbo_stream.prepend("#{turbo_stream_target_name}::Lists",
                partial: "#{partial_name}/partials/list",
                locals: { resource: resource }.merge(local_variable_turbo_streams)
              ),
              turbo_stream.update("flash-message", partial: "shared/global/flash_message")
            ].push(*additional_render_turbo_stream)
          end
        end
      end
    end

    def show
      yield if block_given?

      respond_to do |format|
        format.html
        format.json { render json: resource, status: 200 }
        format.js

        format.turbo_stream do
          render turbo_stream: turbo_stream.update("#{turbo_stream_target_name}::Show",
                partial: "#{partial_name}/partials/show",
                locals: { resource: resource }.merge(local_variable_turbo_streams))
        end unless @skip_render_turbo_stream
      end
    end

    def edit
      yield if block_given?
      initialize_relations

      respond_to do |format|
        format.html
        format.json { render json: resource, status: 200 }
        format.js
        format.turbo_stream do
          render turbo_stream: turbo_stream.update("#{turbo_stream_target_name}::Form",
                 partial: "#{partial_name}/partials/form",
                 locals: { resource: resource }.merge(local_variable_turbo_streams))
        end
      end
    end

    def update
      yield if block_given?

      respond_to do |format|
        if resource.update(given_params)
          set_flash_message(:notice, "global.notice.data_updated")
          format.html { redirect_to next_redirect_path and return }
          format.json { render json: resource, status: 200 }
        else
          message         = resource&.errors&.full_messages&.join(", ")
          flash[:alert] ||= message.present? ? message : t("global.alert.data_update_failed")
          data_collection if defined?(data_collection)
          default_form_value if defined?(default_form_value)
          if skip_render_html
            format.html { redirect_to next_redirect_path and return }
          else
            format.html { render :edit, status: 422 }
          end
          format.json { render error: message, status: 422 }
        end
        format.js
        format.turbo_stream do
          if resource.errors.present?
            render turbo_stream: turbo_stream.update("flash-message", partial: "shared/global/redirect_to")
          else
            render turbo_stream: [
              turbo_stream.replace("#{turbo_stream_target_name}::#{resource.id}",
                partial: turbo_stream_partial,
                locals: { resource: resource }.merge(local_variable_turbo_streams)
              ),
              turbo_stream.update("flash-message", partial: "shared/global/flash_message")
            ].push(*additional_render_turbo_stream)
          end
        end
      end
    end

    def destroy
      yield if block_given?

      respond_to do |format|
        if destroy_record
          set_flash_message(:notice, "global.notice.data_deleted")
          json_response = { content: { redirect_path: next_redirect_path }, status: 200 }
        else
          set_flash_message(:alert, "global.alert.data_delete_failed")
          json_response = { content: { error: resource.errors.full_messages.join(", ") }, status: 403 }
        end

        format.html { redirect_to next_redirect_path and return }
        format.json { render json: json_response[:content], status: json_response[:status] }
        format.js
        format.turbo_stream do
          if resource.errors.present?
            render turbo_stream: turbo_stream.update("flash-message", partial: "shared/global/redirect_to")
          else
            render turbo_stream: [
              turbo_stream.remove("#{turbo_stream_target_name}::#{resource.id}"),
              turbo_stream.update("flash-message", partial: "shared/global/flash_message")
            ].push(*additional_render_turbo_stream)
          end
        end
      end
    end

    private

    def turbo_frame_request_format
      request.format = :turbo_stream if turbo_frame_request?
    end

    def set_flash_message(type, fallback_key)
      # type is a symbol, e.g. :notice, :alert
      # fallback_key is a translation key, e.g. "global.notice.data_created"
      resource_demodulize = resource.class.name.to_s.gsub("Decorator", "").demodulize.underscore
      flash[type] ||= I18n.t(fallback_key, data: I18n.t("global.#{resource_demodulize}"))
    end

    def resource
      get_variable(resource_name)
    end

    def resources
      get_variable(resources_name)
    end

    def get_resource
      if mine.resources_action.include?(action_name)
        set_variable(resources_name, load_resources)
      elsif mine.resource_action.include?(action_name)
        set_variable(resource_name, set_resource)
      end
    end

    def load_resources(index_all = index_all_records)
      resources = eager_loaded_model.order(order_field => order_direction)
      if model.column_names.include?("tenant_owner_id") && current_tenant.present?
        resources = resources.where(tenant_owner_id: current_tenant.id)
      end

      return resources if index_all || !model.respond_to?(:ransack)

      klass_key = group_scopes.keys.select { |x| eager_loaded_model.class.to_s.match?(x) }
      is_any_group_scope = klass_key.count.positive?

      custom_ransack_params
      modified_q = !is_any_group_scope ? ransack_params : ransack_params&.except(*group_scopes[klass_key.first])

      @q = resources.ransack(modified_q)
      @q.result.page(params[:page])
    end

    def custom_ransack_params
      # put code for customize params[:q] here
      return if ransack_params.blank?
      yield if block_given?
    end

    def object_id
      params[:id] || params["#{resource_name}_id"]
    end

    def get_variable(name)
      instance_variable_get("@#{name}")
    end

    def next_redirect_path
      target_path = mine.redirect_path || redirect_path

      begin
        return public_send(target_path) if target_path.instance_of?(Symbol)
        return target_path unless target_path.blank?
        return scoped_polymorphic_url if scoped_routes

        unscoped_polymorphic_url
      rescue StandardError => e
        Rails.logger.error("Routing error: #{e.message}")
        raise ActionController::RoutingError.new(params[:path]), t("global.alert.path_not_found")
      end
    end

    def scoped_polymorphic_url
      plural_key = resource_name.to_s.pluralize.to_sym
      if %w[destroy permanent_destroy export].include?(action_name)
        return polymorphic_url([ current_controller_path, plural_key ])
      end

      return "#{polymorphic_url([ current_controller_path, plural_key ])}/#{resource.id}" if resource.present?

      polymorphic_url([ current_controller_path, plural_key ])
    end

    def unscoped_polymorphic_url
      if %w[destroy permanent_destroy export].include?(action_name)
        return polymorphic_url([ current_controller_path, model ])
      end

      polymorphic_url([ current_controller_path, resource ])
    end

    def set_variable(name, value = nil)
      instance_variable_set("@#{name}", value)
    end

    def set_resource
      return model.new(given_params) if %w[new create].include?(action_name)
      return eager_loaded_model.friendly.find(object_id) if model.respond_to?(:friendly)

      eager_loaded_model.find(object_id)
    end

    def initialize_relations
      init_relations[:has_one].each do |relation|
        resource.send("build_#{relation}") if resource.respond_to?("build_#{relation}") && resource.send(relation).blank?
      end

      init_relations[:has_many].each do |relation|
        if resource.send(relation).is_a?(ActiveRecord::Associations::CollectionProxy)
          resource.send(relation).first_or_initialize
        end
      end
    end

    def destroy_record
      resource.valid? && resource.destroy
    end

    def given_params
      yield if block_given?
      return ActionController::Parameters.new({}) if params[resource_name].blank?

      params.require(resource_name).permit(permitted_column_names, mine.additional_parameters, multi_language_attributes)
    end

    def multi_language_attributes
      return unless model.respond_to?(:mobility_attributes)

      model.translated_fields + model.validated_multi_language_fields
    end

    def group_scopes
      {}
    end

    def is_namespace_resource?
      NAMESPACED_RESOURCES.select { |namespace| mine.name.include?(namespace) }.any?
    end

    def model
      return resource_name.to_s.camelize.constantize unless is_namespace_resource?

      model_name.split("::").map(&:camelize).join("::").safe_constantize
    end

    def model_name
      resource_name("string").underscore.gsub(" ", "_")
    end

    def eager_loaded_model
      if resources_query.present? && resources_action.include?(action_name)
        return model.eager_load(mine.resource_loads).where(resources_query)
      end
      model.eager_load(mine.resource_loads)
    end

    def resource_name(return_format = "sym")
      mine.model_resource ||= default_resource_name
      return mine.model_resource.to_s if return_format.eql?("string")
      return mine.model_resource.to_s if return_format.eql?("localization")

      mine.model_resource.to_s.gsub("::", "_").underscore
    end

    def resources_name
      resource_name.to_s.pluralize
    end

    def default_resource_name
      mine.name.gsub("Controller", "").split("::").last.underscore.singularize.to_sym
    end

    def mine
      self.class
    end

    def partial_name
      "#{mine.name.gsub('Controller', '').split('::').map(&:underscore).join('/')}"
    end

    def turbo_stream_target_name
      custom_turbo_stream_target_name || "#{resource.class.name}"
    end

    def turbo_stream_partial
      "#{partial_name}/partials/#{custom_turbo_stream_target_name || 'list'}"
    end

    def additional_render_turbo_stream
      []
    end

    def permitted_column_names
      @permitted_column_names ||= []
    end

    def skip_render_turbo_stream
      @skip_render_turbo_stream ||= []
    end
  end
end
