require "rails_helper"

# Behaviour every API controller inherits, exercised through an anonymous
# controller so it is tested once rather than in each endpoint's spec.
RSpec.describe Api::BaseController, type: :controller do
  controller(Api::BaseController) do
    def index
      authorize Employee, policy_class: TestPolicy
      policy_scope(Employee, policy_scope_class: TestPolicy::Scope) unless params[:skip_scope]
      head :ok
    end

    def show
      authorize Employee.find(params[:id]), policy_class: TestPolicy unless params[:skip_authorize]
      head :ok
    end

    def create
      authorize Employee, policy_class: TestPolicy
      render_validation_errors(Result.failure({ full_name: [ "can't be blank" ] }).errors)
    end
  end

  # Lets in only logins with the insights.read permission.
  before do
    stub_const("TestPolicy", Class.new(ApplicationPolicy) do
      def index? = show?
      def show? = user.permissions.include?("insights.read")
      def create? = show?
    end)
    stub_const("TestPolicy::Scope", Class.new(ApplicationPolicy::Scope) do
      def resolve = scope.all
    end)
    travel_to Date.new(2026, 3, 10)
  end

  let(:hr_manager) { create(:user, :hr_manager) }
  let(:employee) { create(:employee) }

  def sign_in(user)
    cookies.signed[:session_id] = user.sessions.create!.id
  end

  def json
    response.parsed_body
  end

  it "returns 401 in the error shape without a session" do
    get :show, params: { id: employee.id }

    expect(response).to have_http_status(:unauthorized)
    expect(json).to eq("errors" => { "base" => [ "You need to log in" ] })
  end

  it "runs an action the policy allows" do
    sign_in(hr_manager)

    get :show, params: { id: employee.id }

    expect(response).to have_http_status(:ok)
  end

  it "returns 403 in the error shape when the policy denies the action" do
    sign_in(create(:user))

    get :show, params: { id: employee.id }

    expect(response).to have_http_status(:forbidden)
    expect(json).to eq("errors" => { "base" => [ "You are not allowed to do that" ] })
  end

  it "returns 404 in the error shape for a missing record" do
    sign_in(hr_manager)

    get :show, params: { id: 0 }

    expect(response).to have_http_status(:not_found)
    expect(json).to eq("errors" => { "base" => [ "Not found" ] })
  end

  it "returns 422 with errors keyed by field" do
    sign_in(hr_manager)

    post :create

    expect(response).to have_http_status(:unprocessable_content)
    expect(json).to eq("errors" => { "full_name" => [ "can't be blank" ] })
  end

  it "runs an index that starts from the policy scope" do
    sign_in(hr_manager)

    get :index

    expect(response).to have_http_status(:ok)
  end

  it "fails loudly when an action forgets to authorize" do
    sign_in(hr_manager)

    expect { get :show, params: { id: employee.id, skip_authorize: true } }
      .to raise_error(Pundit::AuthorizationNotPerformedError)
  end

  it "fails loudly when an index forgets the policy scope" do
    sign_in(hr_manager)

    expect { get :index, params: { skip_scope: true } }.to raise_error(Pundit::PolicyScopingNotPerformedError)
  end
end
