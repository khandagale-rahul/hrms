require "rails_helper"

RSpec.describe "Database extensions" do
  it "enables pg_trgm for fast 'contains' search on employee names" do
    expect(ActiveRecord::Base.connection.extension_enabled?("pg_trgm")).to be(true)
  end
end
