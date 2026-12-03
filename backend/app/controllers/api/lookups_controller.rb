module Api
  # Countries, departments, job titles and exchange rates, in one response.
  class LookupsController < BaseController
    def show
      authorize :lookups

      render json: LookupsSerializer.new.as_json
    end
  end
end
