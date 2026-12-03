require "rails_helper"

RSpec.describe EmployeePolicy do
  subject { described_class }

  permissions :index? do
    it "lets a login with employees.read_all list employees" do
      expect(subject).to permit(build_stubbed(:user, :hr_manager), Employee)
    end

    it "refuses a login without employees.read_all" do
      expect(subject).not_to permit(build_stubbed(:user), Employee)
    end
  end

  permissions :export? do
    it "lets a login with employees.read_all export employees" do
      expect(subject).to permit(build_stubbed(:user, :hr_manager), Employee)
    end

    it "refuses a login without employees.read_all" do
      expect(subject).not_to permit(build_stubbed(:user), Employee)
    end
  end

  permissions :create? do
    it "lets a login with employees.write create employees" do
      expect(subject).to permit(build(:user, :hr_manager), Employee)
    end

    it "refuses a login without employees.write" do
      expect(subject).not_to permit(build(:user), Employee)
    end
  end

  permissions :update? do
    it "lets a login with employees.write edit employees" do
      expect(subject).to permit(build_stubbed(:user, :hr_manager), build_stubbed(:employee))
    end

    it "refuses a login without employees.write, even for its own record" do
      employee = build_stubbed(:employee)

      expect(subject).not_to permit(build_stubbed(:user, employee: employee), employee)
    end
  end

  permissions :separate? do
    it "lets a login with employees.write separate employees" do
      expect(subject).to permit(build_stubbed(:user, :hr_manager), build_stubbed(:employee))
    end

    it "refuses a login without employees.write, even for its own record" do
      employee = build_stubbed(:employee)

      expect(subject).not_to permit(build_stubbed(:user, employee: employee), employee)
    end
  end

  permissions :show? do
    let(:employee) { build_stubbed(:employee) }

    it "lets a login with employees.read_all see any employee" do
      expect(subject).to permit(build_stubbed(:user, :hr_manager), employee)
    end

    it "lets a login see its own employee record" do
      expect(subject).to permit(build_stubbed(:user, employee: employee), employee)
    end

    it "refuses a login without employees.read_all someone else's record" do
      expect(subject).not_to permit(build_stubbed(:user), employee)
    end
  end

  describe "scope" do
    let!(:own) { create(:employee) }
    let!(:other) { create(:employee) }

    def resolve(user)
      described_class::Scope.new(user, Employee).resolve
    end

    it "gives a login with employees.read_all every employee" do
      expect(resolve(create(:user, :hr_manager, employee: own))).to include(own, other)
    end

    it "gives any other login only its own employee" do
      expect(resolve(create(:user, employee: own))).to contain_exactly(own)
    end
  end
end
