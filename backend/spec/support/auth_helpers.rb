# sign_in_as(user) for request specs: logs in through the real endpoint, so
# later requests in the example carry the session cookie.
module AuthHelpers
  def sign_in_as(user, password: "s3cret-pass")
    post "/api/session", params: { email: user.employee.email, password: password }, as: :json
    raise "sign in failed with #{response.status}" unless response.status == 201
  end
end

RSpec.configure do |config|
  config.include AuthHelpers, type: :request
end
