require "rails_helper"

RSpec.describe SalaryPolicy do
  subject { described_class }

  permissions :index? do
    it "lets any login list salaries; the scope decides whose" do
      expect(subject).to permit(build_stubbed(:user), Salary)
    end
  end

  permissions :create? do
    it "lets a login with salaries.write record salaries" do
      expect(subject).to permit(build_stubbed(:user, :hr_manager), Salary)
    end

    it "refuses a login without salaries.write" do
      expect(subject).not_to permit(build_stubbed(:user), Salary)
    end
  end

  describe "scope" do
    let!(:own) { create(:salary) }
    let!(:other) { create(:salary) }

    def resolve(user)
      described_class::Scope.new(user, Salary).resolve
    end

    it "gives a login that sees every employee every salary" do
      expect(resolve(create(:user, :hr_manager, employee: own.employee))).to include(own, other)
    end

    it "gives any other login only its own employee's salaries" do
      expect(resolve(create(:user, employee: own.employee))).to contain_exactly(own)
    end
  end
end
