require "rails_helper"

RSpec.describe "Separation API", type: :request do
  before { travel_to Date.new(2026, 3, 10) }

  let(:hr_manager) { create(:user, :hr_manager) }
  let(:employee) { create(:employee, :active, hired_on: Date.new(2024, 1, 15)) }
  let(:attributes) { { separated_on: "2026-02-28", separation_category: "resigned", separation_reason: "Moved abroad" } }

  def json
    response.parsed_body
  end

  def separate(params = attributes, for_employee: employee)
    post "/api/employees/#{for_employee.id}/separation", params: { separation: params }, as: :json
  end

  it "separates the employee and returns their profile" do
    sign_in_as(hr_manager)

    separate

    expect(response).to have_http_status(:created)
    expect(json["employee"]).to include("id" => employee.id, "status" => "separated",
                                        "separated_on" => "2026-02-28", "separation_category" => "resigned",
                                        "separation_reason" => "Moved abroad")
  end

  it "ends the separated employee's sessions" do
    create(:user, employee: employee).sessions.create!
    sign_in_as(hr_manager)

    expect { separate }.to change(Session, :count).by(-1)
  end

  it "returns 422 with errors keyed by field" do
    sign_in_as(hr_manager)

    separate({ separated_on: "2026-03-11", separation_category: "" })

    expect(response).to have_http_status(:unprocessable_content)
    expect(json["errors"].keys).to contain_exactly("separated_on", "separation_category")
  end

  it "returns 422 for an employee who is already separated" do
    sign_in_as(hr_manager)
    separate

    separate

    expect(response).to have_http_status(:unprocessable_content)
    expect(json["errors"]).to eq("base" => [ "Employee is already separated" ])
  end

  it "returns 403 to an employee login for its own record and changes nothing" do
    sign_in_as(create(:user, employee: employee))

    separate

    expect(response).to have_http_status(:forbidden)
    expect(employee.reload).to be_active
  end

  it "returns 404 to an employee login for someone else's record" do
    sign_in_as(create(:user))

    separate

    expect(response).to have_http_status(:not_found)
  end

  it "returns 401 without a login" do
    separate

    expect(response).to have_http_status(:unauthorized)
  end
end
