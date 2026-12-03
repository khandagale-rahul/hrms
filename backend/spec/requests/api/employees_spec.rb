require "rails_helper"

RSpec.describe "Employees API", type: :request do
  before { travel_to Date.new(2026, 3, 10) }

  let(:hr_manager) { create(:user, :hr_manager) }

  def json
    response.parsed_body
  end

  describe "POST /api/employees" do
    let(:india) { create(:country, code: "IN", exchange_rate: create(:exchange_rate, currency_code: "INR")) }
    let(:attributes) do
      {
        full_name: "Asha Rao",
        email: "asha@acme.test",
        country_code: india.code,
        department_id: create(:department).id,
        job_title_id: create(:job_title).id,
        hired_on: "2025-04-01",
        salary_amount: "1800000.00"
      }
    end

    def create_employee(overrides = {})
      post "/api/employees", params: { employee: attributes.merge(overrides) }, as: :json
    end

    it "creates the employee and returns it with its employee code" do
      sign_in_as(hr_manager)

      create_employee

      expect(response).to have_http_status(:created)
      expect(json["employee"]).to include(
        "id" => Employee.find_by!(email: "asha@acme.test").id,
        "employee_code" => match(/\AEMP-\d{5}\z/),
        "full_name" => "Asha Rao",
        "country_code" => "IN"
      )
    end

    it "records the logged-in user as the one who entered the first salary" do
      sign_in_as(hr_manager)

      create_employee

      expect(Employee.find_by!(email: "asha@acme.test").salaries.sole.changed_by).to eq(hr_manager)
    end

    it "ignores an employee code sent by the client" do
      sign_in_as(hr_manager)

      create_employee(employee_code: "EMP-99999")

      expect(json["employee"]["employee_code"]).not_to eq("EMP-99999")
    end

    it "returns 422 with errors keyed by the form's fields" do
      sign_in_as(hr_manager)

      create_employee(email: "", salary_amount: "0")

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["errors"].keys).to contain_exactly("email", "salary_amount")
    end

    it "returns 400 in the error shape for an empty body" do
      sign_in_as(hr_manager)

      post "/api/employees", params: {}, as: :json

      expect(response).to have_http_status(:bad_request)
      expect(json).to eq("errors" => { "base" => [ "Missing or invalid parameter: employee" ] })
    end

    it "returns 403 for a login without employees.write and creates nothing" do
      sign_in_as(create(:user))

      expect { create_employee }.not_to change(Employee, :count)
      expect(response).to have_http_status(:forbidden)
    end

    it "returns 401 without a login" do
      create_employee

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
