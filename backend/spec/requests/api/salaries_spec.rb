require "rails_helper"

RSpec.describe "Salaries API", type: :request do
  before { travel_to Date.new(2026, 3, 10) }

  let(:hr_manager) { create(:user, :hr_manager, employee: create(:employee, :active, full_name: "Hema Iyer")) }
  let(:india) { create(:country, code: "IN", exchange_rate: create(:exchange_rate, currency_code: "INR")) }
  let(:employee) { create(:employee, :active, country: india, hired_on: Date.new(2024, 1, 15)) }

  before { create(:salary, employee: employee, amount: "1500000.00", effective_on: Date.new(2024, 1, 15)) }

  def json
    response.parsed_body
  end

  describe "GET /api/employees/:id/salaries" do
    it "returns the salary history, newest first, with who entered each salary" do
      create(:salary, employee: employee, amount: "1800000.00", effective_on: Date.new(2025, 4, 1),
                      changed_by: hr_manager)
      sign_in_as(hr_manager)

      get "/api/employees/#{employee.id}/salaries", as: :json

      expect(response).to have_http_status(:ok)
      expect(json["salaries"]).to match([
        { "id" => Integer, "amount" => "1800000.00", "currency" => "INR", "effective_on" => "2025-04-01",
          "changed_by_name" => "Hema Iyer" },
        { "id" => Integer, "amount" => "1500000.00", "currency" => "INR", "effective_on" => "2024-01-15",
          "changed_by_name" => nil }
      ])
    end

    it "lets an employee login see its own salary history" do
      sign_in_as(create(:user, employee: employee))

      get "/api/employees/#{employee.id}/salaries", as: :json

      expect(response).to have_http_status(:ok)
      expect(json["salaries"].size).to eq(1)
    end

    it "returns 404 to an employee login for someone else's salaries" do
      sign_in_as(create(:user))

      get "/api/employees/#{employee.id}/salaries", as: :json

      expect(response).to have_http_status(:not_found)
    end

    it "returns 404 for an employee that does not exist" do
      sign_in_as(hr_manager)

      get "/api/employees/0/salaries", as: :json

      expect(response).to have_http_status(:not_found)
    end

    it "returns 401 without a login" do
      get "/api/employees/#{employee.id}/salaries", as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "POST /api/employees/:id/salaries" do
    def record_salary(attributes = { amount: "1800000.00", effective_on: "2025-04-01" }, for_employee: employee)
      post "/api/employees/#{for_employee.id}/salaries", params: { salary: attributes }, as: :json
    end

    it "records the salary and returns it" do
      sign_in_as(hr_manager)

      record_salary

      expect(response).to have_http_status(:created)
      expect(json["salary"]).to include("amount" => "1800000.00", "currency" => "INR",
                                        "effective_on" => "2025-04-01", "changed_by_name" => "Hema Iyer")
      expect(employee.reload.current_salary.amount).to eq(BigDecimal("1800000.00"))
    end

    it "takes the currency from the employee's country, never from the request" do
      sign_in_as(hr_manager)

      record_salary({ amount: "1800000.00", effective_on: "2025-04-01", currency: "USD" })

      expect(json["salary"]["currency"]).to eq("INR")
    end

    it "returns 422 with errors keyed by field" do
      sign_in_as(hr_manager)

      record_salary({ amount: "0", effective_on: "2026-03-11" })

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["errors"].keys).to contain_exactly("amount", "effective_on")
    end

    it "returns 422 for a separated employee" do
      employee.employments.sole.update!(separated_on: Date.new(2025, 6, 30), separation_category: "resigned")
      sign_in_as(hr_manager)

      record_salary

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["errors"]).to eq("base" => [ "can't be recorded without an open employment" ])
    end

    it "returns 403 to an employee login for its own record and records nothing" do
      sign_in_as(create(:user, employee: employee))

      expect { record_salary }.not_to change(Salary, :count)
      expect(response).to have_http_status(:forbidden)
    end

    it "returns 404 to an employee login for someone else's record" do
      sign_in_as(create(:user))

      record_salary

      expect(response).to have_http_status(:not_found)
    end

    it "returns 401 without a login" do
      record_salary

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
