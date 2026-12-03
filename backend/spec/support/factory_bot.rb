# Lets specs call build / create / attributes_for without the FactoryBot prefix.
RSpec.configure do |config|
  config.include FactoryBot::Syntax::Methods
end
