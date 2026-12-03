require "rails_helper"

RSpec.describe "Employees API", type: :request do
  before { travel_to Date.new(2026, 3, 10) }

  let(:hr_manager) { create(:user, :hr_manager) }

  def json
    response.parsed_body
  end

  describe "GET /api/employees" do
    let(:india) do
      create(:country, code: "IN", name: "India",
                       exchange_rate: create(:exchange_rate, currency_code: "INR", usd_per_unit: "0.012"))
    end
    let!(:asha) do
      create(:employee, :active, full_name: "Asha Rao", email: "asha@acme.test", country: india,
                                 hired_on: Date.new(2024, 1, 15))
    end

    before { create(:salary, employee: asha, amount: "1800000.00", effective_on: Date.new(2024, 1, 15)) }

    it "returns a page of employees with their current salary and the paging details" do
      sign_in_as(hr_manager)

      get "/api/employees", params: { q: "Asha" }

      expect(response).to have_http_status(:ok)
      expect(json["employees"].sole).to include(
        "id" => asha.id,
        "full_name" => "Asha Rao",
        "country" => { "code" => "IN", "name" => "India", "currency_code" => "INR" },
        "status" => "active",
        "salary" => { "amount" => "1800000.00", "currency" => "INR", "amount_usd" => "21600.00" }
      )
      expect(json["meta"]).to eq("page" => 1, "per_page" => 25, "total_count" => 1, "total_pages" => 1)
    end

    it "pages through the results" do
      sign_in_as(hr_manager)

      get "/api/employees", params: { sort: "name", page: 2, per_page: 1 }

      # Asha, then the HR Manager's own employee record.
      expect(json["employees"].map { |row| row["id"] }).to eq([ hr_manager.employee_id ])
      expect(json["meta"]).to include("page" => 2, "per_page" => 1, "total_count" => 2, "total_pages" => 2)
    end

    it "caps the page size at 100" do
      sign_in_as(hr_manager)

      get "/api/employees", params: { per_page: 1000 }

      expect(json["meta"]["per_page"]).to eq(100)
    end

    it "returns an empty page past the last one" do
      sign_in_as(hr_manager)

      get "/api/employees", params: { page: 99 }

      expect(response).to have_http_status(:ok)
      expect(json["employees"]).to be_empty
    end

    it "returns 403 to a login without employees.read_all" do
      sign_in_as(create(:user))

      get "/api/employees"

      expect(response).to have_http_status(:forbidden)
    end

    it "returns 401 without a login" do
      get "/api/employees"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /api/employees/export.csv" do
    let!(:asha) { create(:employee, :active, full_name: "Asha Rao", country: create(:country, code: "IN")) }
    let!(:bob) { create(:employee, :active, full_name: "Bob Stone", country: create(:country, code: "US")) }

    def exported_names
      CSV.parse(response.body.delete_prefix(EmployeeCsvSerializer::BOM), headers: true).map { |row| row["Full name"] }
    end

    it "downloads the employees as a dated CSV file" do
      sign_in_as(hr_manager)

      get "/api/employees/export.csv"

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("text/csv")
      expect(response.headers["Content-Disposition"]).to include('attachment; filename="employees-2026-03-10.csv"')
    end

    it "applies the list's search, filters and sort" do
      sign_in_as(hr_manager)

      get "/api/employees/export.csv", params: { country: "IN", sort: "name" }

      expect(exported_names).to eq([ "Asha Rao" ])
    end

    it "exports every matching row, not one page" do
      create(:employee, :active, full_name: "Chen Li", country: asha.country)
      sign_in_as(hr_manager)

      get "/api/employees/export.csv", params: { country: "IN", per_page: 1, page: 1 }

      expect(exported_names).to contain_exactly("Asha Rao", "Chen Li")
    end

    it "returns 403 to a login without employees.read_all" do
      sign_in_as(create(:user))

      get "/api/employees/export.csv"

      expect(response).to have_http_status(:forbidden)
    end

    it "returns 401 without a login" do
      get "/api/employees/export.csv"

      expect(response).to have_http_status(:unauthorized)
    end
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
        "status" => "active",
        "hired_on" => "2025-04-01"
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

  describe "GET /api/employees/:id" do
    let(:employee) do
      create(:employee, :active,
             full_name: "Asha Rao",
             email: "asha@acme.test",
             country: create(:country, code: "IN", name: "India",
                                       exchange_rate: create(:exchange_rate, currency_code: "INR")),
             department: create(:department, name: "Engineering"),
             job_title: create(:job_title, name: "Software Engineer"),
             hired_on: Date.new(2024, 1, 15))
    end

    it "returns the employee's profile with lookup names and employment" do
      sign_in_as(hr_manager)

      get "/api/employees/#{employee.id}", as: :json

      expect(response).to have_http_status(:ok)
      expect(json["employee"]).to eq(
        "id" => employee.id,
        "employee_code" => employee.employee_code,
        "full_name" => "Asha Rao",
        "email" => "asha@acme.test",
        "country" => { "code" => "IN", "name" => "India", "currency_code" => "INR" },
        "department" => { "id" => employee.department_id, "name" => "Engineering" },
        "job_title" => { "id" => employee.job_title_id, "name" => "Software Engineer" },
        "status" => "active",
        "hired_on" => "2024-01-15",
        "separated_on" => nil,
        "separation_category" => nil,
        "separation_reason" => nil
      )
    end

    it "shows a separated employee with the separation details" do
      separated = create(:employee)
      create(:employment, :separated, employee: separated, hired_on: Date.new(2024, 1, 15),
                                      separation_reason: "Moved abroad")
      sign_in_as(hr_manager)

      get "/api/employees/#{separated.id}", as: :json

      expect(json["employee"]).to include(
        "status" => "separated",
        "separated_on" => "2025-06-30",
        "separation_category" => "resigned",
        "separation_reason" => "Moved abroad"
      )
    end

    it "lets an employee login see its own record" do
      sign_in_as(create(:user, employee: employee))

      get "/api/employees/#{employee.id}", as: :json

      expect(response).to have_http_status(:ok)
      expect(json["employee"]["id"]).to eq(employee.id)
    end

    it "returns 404 to an employee login for someone else's record, hiding that it exists" do
      sign_in_as(create(:user))

      get "/api/employees/#{employee.id}", as: :json

      expect(response).to have_http_status(:not_found)
    end

    it "returns 404 for an id that does not exist" do
      sign_in_as(hr_manager)

      get "/api/employees/0", as: :json

      expect(response).to have_http_status(:not_found)
    end

    it "returns 401 without a login" do
      get "/api/employees/#{employee.id}", as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "PATCH /api/employees/:id" do
    let(:employee) { create(:employee, :active, full_name: "Asha Rao", email: "asha@acme.test") }

    def update_employee(attributes, for_employee: employee)
      patch "/api/employees/#{for_employee.id}", params: { employee: attributes }, as: :json
    end

    it "updates the profile and returns it" do
      department = create(:department, name: "Finance")
      sign_in_as(hr_manager)

      update_employee({ full_name: "Asha R. Rao", department_id: department.id })

      expect(response).to have_http_status(:ok)
      expect(json["employee"]).to include("full_name" => "Asha R. Rao",
                                          "department" => { "id" => department.id, "name" => "Finance" })
    end

    it "ignores a salary sent with the profile" do
      create(:salary, employee: employee, amount: "75000.00")
      sign_in_as(hr_manager)

      update_employee({ full_name: "Asha R. Rao", salary_amount: "1" })

      expect(response).to have_http_status(:ok)
      expect(employee.reload.current_salary.amount).to eq(BigDecimal("75000.00"))
    end

    it "returns 422 with errors keyed by field" do
      sign_in_as(hr_manager)

      update_employee({ full_name: "", department_id: 0 })

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["errors"].keys).to contain_exactly("full_name", "department_id")
    end

    it "returns 403 to an employee login for its own record and changes nothing" do
      sign_in_as(create(:user, employee: employee))

      update_employee({ full_name: "Someone Else" })

      expect(response).to have_http_status(:forbidden)
      expect(employee.reload.full_name).to eq("Asha Rao")
    end

    it "returns 404 to an employee login for someone else's record" do
      sign_in_as(create(:user))

      update_employee({ full_name: "Someone Else" })

      expect(response).to have_http_status(:not_found)
    end

    it "returns 401 without a login" do
      update_employee({ full_name: "Someone Else" })

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
