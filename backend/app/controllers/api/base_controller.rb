module Api
  # Parent of every API controller. Authorization is mandatory: an action
  # that never calls authorize, or an index that never calls policy_scope,
  # raises instead of quietly returning data. Every error uses one shape:
  # { errors: { field: [messages] } }, with "base" for non-field errors.
  class BaseController < ApplicationController
    include Pundit::Authorization

    after_action :verify_authorized
    # A condition, not only: :index, which raises in controllers without an index.
    after_action :verify_policy_scoped, if: -> { action_name == "index" }

    # 404 rather than 403 for records outside the user's scope, so their
    # existence is not revealed: scoped finds raise RecordNotFound.
    rescue_from ActiveRecord::RecordNotFound do
      render_error("Not found", status: :not_found)
    end

    # A body without the expected root key, e.g. { employee: { ... } }.
    rescue_from ActionController::ParameterMissing do |error|
      render_error("Missing or invalid parameter: #{error.param}", status: :bad_request)
    end

    rescue_from Pundit::NotAuthorizedError do
      render_error("You are not allowed to do that", status: :forbidden)
    end

    private

    def pundit_user
      Current.user
    end

    def render_error(message, status:)
      render json: { errors: { base: [ message ] } }, status: status
    end

    # For a failed service Result: errors keyed by the fields the form sends.
    def render_validation_errors(errors)
      render json: { errors: errors }, status: :unprocessable_content
    end
  end
end
