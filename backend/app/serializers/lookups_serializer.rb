# Reference data the UI needs for forms, filters and USD conversion notes.
# Rates are strings, like money amounts, so no precision is lost in the browser.
class LookupsSerializer
  def as_json(*)
    {
      countries: Country.order(:name).map do |country|
        { code: country.code, name: country.name, currency_code: country.currency_code }
      end,
      departments: Department.order(:name).map { |department| { id: department.id, name: department.name } },
      job_titles: JobTitle.order(:name).map { |job_title| { id: job_title.id, name: job_title.name } },
      exchange_rates: ExchangeRate.order(:currency_code).map do |rate|
        { currency_code: rate.currency_code, usd_per_unit: rate.usd_per_unit.to_s("F"), as_of: rate.as_of }
      end
    }
  end
end
