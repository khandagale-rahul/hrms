module Api
  # Log in, current user, log out.
  class SessionsController < ApplicationController
    allow_unauthenticated_access only: :create
    rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
      render json: { errors: { base: [ "Too many login attempts. Try again in a few minutes." ] } },
             status: :too_many_requests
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
        render json: { errors: { base: [ "Invalid email or password" ] } }, status: :unauthorized
      end
    end

    def destroy
      terminate_session
      head :no_content
    end
  end
end
