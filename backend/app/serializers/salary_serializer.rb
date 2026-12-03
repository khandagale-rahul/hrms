# One salary row. The amount is a string with two decimals: a JSON number
# would become a float in the browser and could lose precision.
class SalarySerializer
  def self.collection(salaries)
    { salaries: salaries.map { |salary| new(salary).attributes } }
  end

  def self.format_amount(amount)
    ActiveSupport::NumberHelper.number_to_rounded(amount, precision: 2)
  end

  def initialize(salary)
    @salary = salary
  end

  def as_json(*)
    { salary: attributes }
  end

  def attributes
    {
      id: @salary.id,
      amount: self.class.format_amount(@salary.amount),
      currency: @salary.currency,
      effective_on: @salary.effective_on,
      # Empty for rows created outside the app (the seed).
      changed_by_name: @salary.changed_by&.employee&.full_name
    }
  end
end
