class ApplicationController < ActionController::Base
  allow_browser versions: :modern, block: -> { } # never block crawlers or old browsers
  before_action :cache_publicly
  before_action :noindex_preview_hosts

  helper_method :page_meta, :rail_markets, :ticker_items, :footer_data

  # Links for the site-wide footer: every promise page and the latest posts. Cached.
  def footer_data
    @footer_data ||= Rails.cache.fetch("footer/v1", expires_in: 10.minutes) do
      { "promises" => Pledge.ordered.map { |p| { "slug" => p.slug, "title" => p.title } },
        "posts" => WeeklyPost.published.limit(3).map { |w| { "slug" => w.slug, "title" => w.title } },
        "updated" => [Pledge.maximum(:last_checked_at), Market.maximum(:last_seen_at)].compact.max }
    end
  end

  def ticker_items = (@ticker_items ||= Rails.cache.fetch("ticker/v2", expires_in: 10.minutes) { Ticker.items })

  def page_meta = (@page_meta ||= {})

  # Every open market for the sidebar: Kalshi first; markets about the mayor or a promise first; then by volume. Cached; the market sync runs hourly.
  def rail_markets
    @rail_markets ||= Rails.cache.fetch("rail_markets/v3", expires_in: 10.minutes) do
      markets = Market.open_markets.includes(:pledge).by_volume.to_a
      week_ago = MarketPrice.where(market_id: markets.map(&:id), observed_at: ..7.days.ago)
                            .order(:observed_at).pluck(:market_id, :yes_price).to_h
      markets.sort_by.with_index { |m, i| [m.source == "kalshi" ? 0 : 1, (m.pledge_id || m.title.match?(/mamdani/i)) ? 0 : 1, i] }.map do |m|
        old = week_ago[m.id]
        { "title" => m.display_title, "url" => m.url, "source" => m.source_label, "yes" => m.yes_percent, "no" => m.no_percent,
          "change" => (old && m.yes_price ? ((m.yes_price - old) * 100).round(1).to_f : nil),
          "promise" => m.pledge && { "slug" => m.pledge.slug, "title" => m.pledge.title } }
      end
    end
  end

  private

  def meta(title:, description:, canonical: request.path, type: "website", json_ld: [])
    page_meta.merge!(title:, description:, canonical: "#{SITE_URL}#{canonical}", type:, json_ld:)
  end

  # The fly.dev preview must not compete with monitormamdani.com in search.
  def noindex_preview_hosts
    response.headers["X-Robots-Tag"] = "noindex" unless request.host.end_with?("monitormamdani.com") || request.host == "localhost"
  end

  def cache_publicly
    # Short browser cache so a deploy or a data sync shows within a minute.
    expires_in 1.minute, public: true if request.get? || request.head?
  end
end
