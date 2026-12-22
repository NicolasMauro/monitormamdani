module Admin
  class DashboardController < ApplicationController
    skip_before_action :cache_publicly
    http_basic_authenticate_with name: "admin", password: ENV.fetch("ADMIN_PASSWORD", SecureRandom.hex(32))

    def show
      @signups = Signup.count
      @recent_signups = Signup.order(created_at: :desc).limit(20)
      @spend_30d = ApiCall.where(created_at: 30.days.ago..).group(:provider).sum(:cost_usd)
      @calls = ApiCall.order(created_at: :desc).limit(30)
      @pledges = Pledge.ordered
      render layout: "application"
    end

    def signups
      csv = CSV.generate { |c| c << %w[email source_path created_at]; Signup.order(:created_at).each { |s| c << [s.email, s.source_path, s.created_at.iso8601] } }
      send_data csv, filename: "monitormamdani-signups-#{Date.current}.csv"
    end
  end
end
