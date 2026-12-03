# A lookup table rather than free text, so "Software Engineer" and
# "software engineer" can never split salary stats into two groups.
class JobTitle < ApplicationRecord
  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, uniqueness: { case_sensitive: false }
end
