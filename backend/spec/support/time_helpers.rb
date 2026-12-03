# travel_to / freeze_time for specs where "today" matters.
# Each example travels back automatically when it ends.
RSpec.configure do |config|
  config.include ActiveSupport::Testing::TimeHelpers
end
