# A lookup table rather than free text, so "Engineering" and "engineering"
# can never split headcount and cost stats into two groups.
class Department < ApplicationRecord
  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, uniqueness: { case_sensitive: false }
end
