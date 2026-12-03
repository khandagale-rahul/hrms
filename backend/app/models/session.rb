# == Schema Information
#
# Table name: sessions
#
#  id         :bigint           not null, primary key
#  ip_address :string
#  user_agent :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_sessions_on_user_id  (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
# A login session. Its id sits in the browser's signed cookie; deleting the
# row logs that browser out.
class Session < ApplicationRecord
  # Salary data: a login lasts one working day at most, enforced here as
  # well as by the cookie's expiry, so a copied cookie cannot outlive it.
  LIFETIME = 1.day

  belongs_to :user

  scope :unexpired, -> { where(created_at: LIFETIME.ago..) }
end
