require "rails_helper"

RSpec.describe User do
  before { travel_to Date.new(2026, 3, 10) }

  describe "validations" do
    it "is valid with an employee, a password and a role" do
      expect(build(:user)).to be_valid
    end

    it "requires an employee" do
      user = build(:user, employee: nil)

      expect(user).not_to be_valid
      expect(user.errors[:employee]).to include("must exist")
    end

    it "allows only one login per employee" do
      existing = create(:user)
      user = build(:user, employee: existing.employee)

      expect(user).not_to be_valid
      expect(user.errors[:employee_id]).to include("has already been taken")
    end

    it "requires a password" do
      user = build(:user, password: nil)

      expect(user).not_to be_valid
      expect(user.errors[:password]).to include("can't be blank")
    end

    it "defaults to the employee role" do
      expect(User.new.role).to eq("employee")
    end

    it "accepts the hr_manager role" do
      expect(build(:user, :hr_manager)).to be_valid
    end

    it "rejects an unknown role" do
      user = build(:user, role: "admin")

      expect(user).not_to be_valid
      expect(user.errors[:role]).to include("is not included in the list")
    end
  end

  describe "database constraints" do
    it "rejects an unknown role" do
      user = create(:user)

      expect { user.update_column(:role, "admin") }.to raise_error(ActiveRecord::StatementInvalid, /users_role_valid/)
    end

    it "rejects a second login for the same employee" do
      existing = create(:user)
      user = build(:user, employee: existing.employee)

      expect { user.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "#permissions" do
    it "gives the HR Manager full access" do
      expect(build(:user, :hr_manager).permissions)
        .to contain_exactly("employees.read_all", "employees.write", "salaries.write", "insights.read")
    end

    it "gives an employee no extra permissions; they can still see their own record" do
      expect(build(:user).permissions).to be_empty
    end

    it "defines permissions for every role" do
      expect(User::PERMISSIONS.keys).to match_array(User::ROLES)
    end
  end

  describe "#can?" do
    it "is true for a permission the role has" do
      expect(build(:user, :hr_manager).can?("employees.write")).to be(true)
    end

    it "is false for a permission the role lacks" do
      expect(build(:user).can?("employees.write")).to be(false)
    end

    it "raises on an unknown permission, so a typo fails loudly" do
      expect { build(:user).can?("employees.wirte") }.to raise_error(ArgumentError, /unknown permission/)
    end
  end

  describe ".authenticate_by_email" do
    let!(:user) { create(:user, employee: create(:employee, :active, email: "asha@acme.test"), password: "s3cret-pass") }

    it "returns the user for the employee's email and the right password" do
      expect(User.authenticate_by_email(email: "asha@acme.test", password: "s3cret-pass")).to eq(user)
    end

    it "matches the email case-insensitively and ignores surrounding spaces" do
      expect(User.authenticate_by_email(email: "  Asha@ACME.test ", password: "s3cret-pass")).to eq(user)
    end

    it "returns nil for a wrong password" do
      expect(User.authenticate_by_email(email: "asha@acme.test", password: "wrong")).to be_nil
    end

    it "returns nil for an unknown email" do
      expect(User.authenticate_by_email(email: "nobody@acme.test", password: "s3cret-pass")).to be_nil
    end

    it "returns nil for a blank email or password" do
      expect(User.authenticate_by_email(email: nil, password: "s3cret-pass")).to be_nil
      expect(User.authenticate_by_email(email: "asha@acme.test", password: nil)).to be_nil
    end

    it "returns nil for an employee without a login" do
      create(:employee, :active, email: "ravi@acme.test")

      expect(User.authenticate_by_email(email: "ravi@acme.test", password: "s3cret-pass")).to be_nil
    end

    it "returns nil once the employee is separated" do
      user.employee.employments.sole.update!(separated_on: Date.new(2026, 3, 1), separation_category: "resigned")

      expect(User.authenticate_by_email(email: "asha@acme.test", password: "s3cret-pass")).to be_nil
    end
  end
end
