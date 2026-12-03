require "rails_helper"

RSpec.describe Session do
  before { travel_to Time.zone.local(2026, 3, 10, 9, 0) }

  describe ".unexpired" do
    let(:user) { create(:user) }

    it "includes a session started within the last day" do
      session = user.sessions.create!(created_at: 23.hours.ago)

      expect(Session.unexpired).to include(session)
    end

    it "excludes a session started more than a day ago" do
      session = user.sessions.create!(created_at: 1.day.ago - 1.second)

      expect(Session.unexpired).not_to include(session)
    end
  end
end
