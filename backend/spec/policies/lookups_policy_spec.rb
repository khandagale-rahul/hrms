require "rails_helper"

RSpec.describe LookupsPolicy do
  subject { described_class }

  permissions :show? do
    it "lets any login read the reference data" do
      expect(subject).to permit(build_stubbed(:user), :lookups)
    end
  end
end
