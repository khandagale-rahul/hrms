class ApplicationController < ActionController::API
  # API mode leaves cookies out; the login session lives in a signed cookie.
  include ActionController::Cookies
  include Authentication
end
