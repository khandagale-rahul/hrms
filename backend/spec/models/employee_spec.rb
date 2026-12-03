require "rails_helper"

RSpec.describe Employee do
  describe "validations" do
    it "is valid with a name, an email, a country, a department and a job title" do
      expect(build(:employee)).to be_valid
    end

    it "requires a full name" do
      employee = build(:employee, full_name: " ")

      expect(employee).not_to be_valid
      expect(employee.errors[:full_name]).to include("can't be blank")
    end

    it "requires an email" do
      employee = build(:employee, email: nil)

      expect(employee).not_to be_valid
      expect(employee.errors[:email]).to include("can't be blank")
    end

    it "requires a well-formed email" do
      employee = build(:employee, email: "not-an-email")

      expect(employee).not_to be_valid
      expect(employee.errors[:email]).to include("is invalid")
    end

    it "requires an email that is unique regardless of case" do
      create(:employee, email: "asha@acme.test")
      employee = build(:employee, email: "ASHA@acme.test")

      expect(employee).not_to be_valid
      expect(employee.errors[:email]).to include("has already been taken")
    end

    it "requires a country" do
      employee = build(:employee, country: nil)

      expect(employee).not_to be_valid
      expect(employee.errors[:country]).to include("must exist")
    end

    it "requires a department" do
      employee = build(:employee, department: nil)

      expect(employee).not_to be_valid
      expect(employee.errors[:department]).to include("must exist")
    end

    it "requires a job title" do
      employee = build(:employee, job_title: nil)

      expect(employee).not_to be_valid
      expect(employee.errors[:job_title]).to include("must exist")
    end

    it "rejects an employee code that does not look like EMP-00001" do
      employee = build(:employee, employee_code: "E-1")

      expect(employee).not_to be_valid
      expect(employee.errors[:employee_code]).to include("must look like EMP-00001")
    end
  end

  describe "employee code" do
    it "gets the next employee code from the database when saved" do
      first = create(:employee)
      second = create(:employee)

      expect(first.employee_code).to match(/\AEMP-\d{5}\z/)
      expect(second.employee_code.delete_prefix("EMP-").to_i)
        .to eq(first.employee_code.delete_prefix("EMP-").to_i + 1)
    end

    it "does not allow the employee code to change once saved" do
      employee = create(:employee)

      expect { employee.employee_code = "EMP-99999" }.to raise_error(ActiveRecord::ReadonlyAttributeError)
    end
  end

  describe "normalization" do
    it "strips and downcases the email" do
      expect(build(:employee, email: " Asha@ACME.test ").email).to eq("asha@acme.test")
    end

    it "squishes whitespace in the full name" do
      expect(build(:employee, full_name: "  Asha   Rao ").full_name).to eq("Asha Rao")
    end
  end

  describe "database constraints" do
    let(:attrs) do
      {
        full_name: "Asha Rao",
        email: "asha@acme.test",
        country_code: create(:country).code,
        department_id: create(:department).id,
        job_title_id: create(:job_title).id
      }
    end

    it "fills in the employee code when none is given" do
      described_class.insert_all!([ attrs ])

      expect(described_class.last.employee_code).to match(/\AEMP-\d{5}\z/)
    end

    it "rejects a malformed employee code" do
      expect { described_class.insert_all!([ attrs.merge(employee_code: "EMP-1") ]) }
        .to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects a duplicate employee code" do
      described_class.insert_all!([ attrs.merge(employee_code: "EMP-00001") ])

      expect { described_class.insert_all!([ attrs.merge(employee_code: "EMP-00001", email: "other@acme.test") ]) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects an email that differs only in case" do
      described_class.insert_all!([ attrs ])

      expect { described_class.insert_all!([ attrs.merge(email: "ASHA@acme.test") ]) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects an unknown country" do
      expect { described_class.insert_all!([ attrs.merge(country_code: "ZZ") ]) }
        .to raise_error(ActiveRecord::InvalidForeignKey)
    end

    it "rejects an unknown department" do
      expect { described_class.insert_all!([ attrs.merge(department_id: 0) ]) }
        .to raise_error(ActiveRecord::InvalidForeignKey)
    end

    it "rejects an unknown job title" do
      expect { described_class.insert_all!([ attrs.merge(job_title_id: 0) ]) }
        .to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end

  describe "employments" do
    it "cannot be destroyed while it still has employments" do
      employee = create(:employment).employee

      expect(employee.destroy).to be(false)
      expect(employee.errors[:base]).to include("Cannot delete record because dependent employments exist")
    end
  end

  describe "employment status" do
    before { travel_to Date.new(2026, 3, 10) }

    let!(:active) { create(:employment).employee }
    let!(:separated) { create(:employment, :separated).employee }
    let!(:rehired) do
      create(:employee).tap do |employee|
        create(:employment, :separated, employee:, hired_on: Date.new(2020, 2, 1), separated_on: Date.new(2022, 4, 30))
        create(:employment, employee:, hired_on: Date.new(2025, 9, 1))
      end
    end

    it "lists employees whose latest employment is open as active" do
      expect(described_class.active).to contain_exactly(active, rehired)
    end

    it "lists employees whose latest employment is closed as separated" do
      expect(described_class.separated).to contain_exactly(separated)
    end

    it "is active? only while the latest employment is open" do
      expect(active).to be_active
      expect(rehired).to be_active
      expect(separated).not_to be_active
    end

    it "is not active without any employment" do
      expect(create(:employee)).not_to be_active
    end
  end

  describe "salaries" do
    it "cannot be destroyed while it still has salaries" do
      employee = create(:salary).employee
      Employment.where(employee:).delete_all
      employee.reload

      expect(employee.destroy).to be(false)
      expect(employee.errors[:base]).to include("Cannot delete record because dependent salaries exist")
    end
  end
end
