class SignupsController < ApplicationController
  skip_before_action :cache_publicly
  rate_limit to: 5, within: 10.minutes, only: :create

  def create
    return redirect_back_or_to(root_path) if params[:website].present? # honeypot
    signup = Signup.find_or_initialize_by(email: params[:email].to_s.strip.downcase)
    signup.source_path ||= params[:source_path].to_s[0, 200]
    if signup.save
      redirect_back_or_to root_path, notice: "You're on the list. We will email you when we start sending updates."
    else
      redirect_back_or_to root_path, alert: "That email address does not look right."
    end
  end
end
