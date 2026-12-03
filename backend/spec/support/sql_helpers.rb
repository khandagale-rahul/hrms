# sql_during { ... } returns the SQL statements the block ran, for specs
# that check a query is shaped a certain way (e.g. that it takes a lock).
module SqlHelpers
  def sql_during(&block)
    statements = []
    callback = ->(*, payload) { statements << payload[:sql] }
    ActiveSupport::Notifications.subscribed(callback, "sql.active_record", &block)
    statements
  end
end

RSpec.configure do |config|
  config.include SqlHelpers
end
