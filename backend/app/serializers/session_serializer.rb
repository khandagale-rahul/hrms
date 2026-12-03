# The logged-in user for the UI. It sends permissions, not the role name, so
# the UI can only gate features by permission (see User::PERMISSIONS).
class SessionSerializer
  def initialize(user)
    @user = user
  end

  def as_json(*)
    {
      user: {
        id: @user.id,
        employee_id: @user.employee_id,
        full_name: @user.employee.full_name,
        email: @user.employee.email,
        permissions: @user.permissions
      }
    }
  end
end
