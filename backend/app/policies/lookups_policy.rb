# Reference data for forms and filters. Nothing in it is sensitive, so any
# login may read it.
class LookupsPolicy < ApplicationPolicy
  def show?
    true
  end
end
