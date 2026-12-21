class ApplicationController < ActionController::Base
  allow_browser versions: :modern, block: -> {} # never block crawlers or old browsers
  before_action :cache_publicly
  before_action :noindex_preview_hosts

  helper_method :page_meta

  def page_meta = (@page_meta ||= {})

  private

  def meta(title:, description:, canonical: request.path, type: "website", json_ld: [])
    page_meta.merge!(title:, description:, canonical: "#{SITE_URL}#{canonical}", type:, json_ld:)
  end

  # The fly.dev preview must not compete with monitormamdani.com in search.
  def noindex_preview_hosts
    response.headers["X-Robots-Tag"] = "noindex" unless request.host.end_with?("monitormamdani.com") || request.host == "localhost"
  end

  def cache_publicly
    expires_in 10.minutes, public: true, stale_while_revalidate: 1.hour if request.get?
  end
end
