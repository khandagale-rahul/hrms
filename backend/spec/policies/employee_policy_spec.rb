require "rails_helper"

RSpec.describe EmployeePolicy do
  subject { described_class }

  permissions :create? do
    it "lets a login with employees.write create employees" do
      expect(subject).to permit(build(:user, :hr_manager), Employee)
    end

    it "refuses a login without employees.write" do
      expect(subject).not_to permit(build(:user), Employee)
    end
  end
end
