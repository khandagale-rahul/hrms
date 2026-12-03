# What every service's #call returns. Controllers turn a success into
# 200/201 and a failure into 422 with { errors: { field: [messages] } },
# the same way for every endpoint.
Result = Data.define(:record, :errors) do
  def self.success(record)
    new(record:, errors: {})
  end

  # errors: a Hash of field => messages, or a model's ActiveModel::Errors.
  def self.failure(errors, record: nil)
    errors = errors.to_hash
    raise ArgumentError, "a failed result needs at least one error" if errors.empty?

    new(record:, errors:)
  end

  def success?
    errors.empty?
  end

  def failure?
    !success?
  end
end
