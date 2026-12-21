module Sources
  # Polymarket Gamma API: public, no key. One market = one yes/no question.
  module Polymarket
    BASE = "https://gamma-api.polymarket.com".freeze
    QUERIES = %w[mamdani zohran].freeze
    RELEVANT = /mamdani|zohran|new york city|\bnyc\b/i

    module_function

    # Returns an array of normalized market hashes.
    def fetch
      seen = {}
      QUERIES.each do |q|
        [nil, "active"].each do |status|
          url = "#{BASE}/public-search?q=#{q}&limit_per_type=50"
          url += "&events_status=#{status}" if status
          Http.get_json(url).fetch("events", []).each do |event|
            Array(event["markets"]).each do |m|
              next unless m["question"].to_s.match?(RELEVANT)
              seen[m["id"].to_s] ||= normalize(event, m)
            end
          end
        end
      end
      # Keep open markets and markets that closed after inauguration (Jan 1, 2026).
      seen.values.compact.select { |m| !m[:closed] || (m[:closes_at] && m[:closes_at] >= Time.zone.parse("2026-01-01")) }
    end

    def normalize(event, m)
      prices = JSON.parse(m["outcomePrices"].to_s) rescue nil
      return nil unless prices.is_a?(Array) && prices.size == 2
      yes = prices[0].to_f
      closed = m["closed"] == true
      {
        source: "polymarket",
        external_id: m["id"].to_s,
        title: m["question"].to_s.squish,
        url: "https://polymarket.com/event/#{event['slug']}",
        closes_at: (Time.zone.parse(m["endDate"]) rescue nil),
        closed: closed,
        outcome: closed ? (yes >= 0.99 ? "yes" : (yes <= 0.01 ? "no" : nil)) : nil,
        yes_price: yes.round(4),
        volume: m["volumeNum"] || m["volume"].to_f
      }
    end
  end
end
