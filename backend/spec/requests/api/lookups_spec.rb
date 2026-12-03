require "rails_helper"

RSpec.describe "Lookups API", type: :request do
  before { travel_to Date.new(2026, 3, 10) }

  def json
    response.parsed_body
  end

  it "returns countries, departments, job titles and exchange rates, each sorted by name or code" do
    inr = create(:exchange_rate, currency_code: "INR", usd_per_unit: "0.012", as_of: Date.new(2026, 1, 1))
    create(:country, code: "IN", name: "India", exchange_rate: inr)
    create(:country, code: "DE", name: "Germany",
                     exchange_rate: create(:exchange_rate, currency_code: "EUR", usd_per_unit: "1.08"))
    finance = create(:department, name: "Finance")
    engineering = create(:department, name: "Engineering")
    engineer = create(:job_title, name: "Software Engineer")
    analyst = create(:job_title, name: "Analyst")
    sign_in_as(create(:user, employee: create(:employee, :active, country: Country.find("IN"),
                                                                 department: finance, job_title: analyst)))

    get "/api/lookups", as: :json

    expect(response).to have_http_status(:ok)
    expect(json["countries"]).to eq([
      { "code" => "DE", "name" => "Germany", "currency_code" => "EUR" },
      { "code" => "IN", "name" => "India", "currency_code" => "INR" }
    ])
    expect(json["departments"]).to eq([
      { "id" => engineering.id, "name" => "Engineering" },
      { "id" => finance.id, "name" => "Finance" }
    ])
    expect(json["job_titles"]).to eq([
      { "id" => analyst.id, "name" => "Analyst" },
      { "id" => engineer.id, "name" => "Software Engineer" }
    ])
    expect(json["exchange_rates"]).to eq([
      { "currency_code" => "EUR", "usd_per_unit" => "1.08", "as_of" => "2026-01-01" },
      { "currency_code" => "INR", "usd_per_unit" => "0.012", "as_of" => "2026-01-01" }
    ])
  end

  it "returns 401 without a login" do
    get "/api/lookups", as: :json

    expect(response).to have_http_status(:unauthorized)
  end
end
