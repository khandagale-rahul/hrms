require "rails_helper"

RSpec.describe "Parameter filtering" do
  let(:filter) { ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters) }

  it "keeps salary amounts out of the logs" do
    expect(filter.filter("salary_amount" => "1800000.00", "amount" => "90000.00"))
      .to eq("salary_amount" => "[FILTERED]", "amount" => "[FILTERED]")
  end
end
