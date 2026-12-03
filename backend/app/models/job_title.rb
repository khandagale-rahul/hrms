# == Schema Information
#
# Table name: job_titles
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_job_titles_on_lower_name  (lower((name)::text)) UNIQUE
#
# A lookup table rather than free text, so "Software Engineer" and
# "software engineer" can never split salary stats into two groups.
class JobTitle < ApplicationRecord
  has_many :employees, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, uniqueness: { case_sensitive: false }
end
