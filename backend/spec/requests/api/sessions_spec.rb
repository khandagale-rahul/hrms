require "rails_helper"

RSpec.describe "Session API", type: :request do
  before { travel_to Date.new(2026, 3, 10) }

  let(:employee) { create(:employee, :active, full_name: "Asha Rao", email: "asha@acme.test") }
  let!(:user) { create(:user, :hr_manager, employee: employee, password: "s3cret-pass") }

  def json
    response.parsed_body
  end

  describe "POST /api/session" do
    it "logs in with the employee's email and returns the user" do
      post "/api/session", params: { email: "asha@acme.test", password: "s3cret-pass" }, as: :json

      expect(response).to have_http_status(:created)
      expect(json["user"]).to include(
        "id" => user.id,
        "employee_id" => employee.id,
        "full_name" => "Asha Rao",
        "email" => "asha@acme.test"
      )
    end

    it "sets the session id in a signed, httpOnly, SameSite=Strict cookie" do
      post "/api/session", params: { email: "asha@acme.test", password: "s3cret-pass" }, as: :json

      set_cookie = response.headers["Set-Cookie"]
      expect(set_cookie).to match(/session_id=/)
      expect(set_cookie).to match(/httponly/i)
      expect(set_cookie).to match(/samesite=strict/i)
      expect(set_cookie).not_to include("session_id=#{Session.last.id};")
    end

    it "makes the cookie expire after one day" do
      post "/api/session", params: { email: "asha@acme.test", password: "s3cret-pass" }, as: :json

      expires = response.headers["Set-Cookie"][/expires=([^;]+)/i, 1]
      expect(Time.httpdate(expires)).to eq(1.day.from_now.change(usec: 0))
    end

    it "records the new session" do
      expect {
        post "/api/session", params: { email: "asha@acme.test", password: "s3cret-pass" }, as: :json
      }.to change(user.sessions, :count).by(1)
    end

    it "rejects a wrong password with 401 and no cookie" do
      post "/api/session", params: { email: "asha@acme.test", password: "wrong" }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(json).to eq("errors" => { "base" => [ "Invalid email or password" ] })
      expect(response.headers["Set-Cookie"]).to be_nil
    end

    it "rejects a separated employee with the same message" do
      employee.employments.sole.update!(separated_on: Date.new(2026, 3, 1), separation_category: "resigned")

      post "/api/session", params: { email: "asha@acme.test", password: "s3cret-pass" }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(json).to eq("errors" => { "base" => [ "Invalid email or password" ] })
    end

    it "returns 429 with the error shape once login attempts are rate limited" do
      allow(Api::SessionsController.cache_store).to receive(:increment).and_return(11)

      post "/api/session", params: { email: "asha@acme.test", password: "s3cret-pass" }, as: :json

      expect(response).to have_http_status(:too_many_requests)
      expect(json).to eq("errors" => { "base" => [ "Too many login attempts. Try again in a few minutes." ] })
    end
  end

  describe "GET /api/session" do
    it "returns the current user with their permissions" do
      sign_in_as(user)

      get "/api/session", as: :json

      expect(response).to have_http_status(:ok)
      expect(json["user"]).to include("id" => user.id, "employee_id" => employee.id)
      expect(json["user"]["permissions"]).to match_array(User::PERMISSIONS.fetch("hr_manager"))
    end

    it "never exposes the password digest or the role name" do
      sign_in_as(user)

      get "/api/session", as: :json

      expect(json["user"].keys).not_to include("password_digest", "role")
    end

    it "returns 401 once the session is more than a day old" do
      sign_in_as(user)
      travel 1.day + 1.second

      get "/api/session", as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 401 with the error shape without a session" do
      get "/api/session", as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(json).to eq("errors" => { "base" => [ "You need to log in" ] })
    end
  end

  describe "DELETE /api/session" do
    it "logs out and ends the session" do
      sign_in_as(user)

      expect { delete "/api/session", as: :json }.to change(Session, :count).by(-1)
      expect(response).to have_http_status(:no_content)

      get "/api/session", as: :json
      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 401 without a session" do
      delete "/api/session", as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
