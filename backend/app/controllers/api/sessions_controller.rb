module Api
  # Log in, current user, log out. Acts only on the caller's own session,
  # so there is no record to authorize.
  class SessionsController < BaseController
    skip_after_action :verify_authorized
    allow_unauthenticated_access only: :create
    rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
      render_error("Too many login attempts. Try again in a few minutes.", status: :too_many_requests)
    }

    def show
      render json: SessionSerializer.new(Current.user).as_json
    end

    # The same message for an unknown email, a wrong password or a separated
    # employee, so the response does not reveal which emails have logins.
    def create
      user = User.authenticate_by_email(email: params[:email], password: params[:password])

      if user
        start_new_session_for(user)
        render json: SessionSerializer.new(user).as_json, status: :created
      else
        render_error("Invalid email or password", status: :unauthorized)
      end
    end

    def destroy
      terminate_session
      head :no_content
    end
  end
end
