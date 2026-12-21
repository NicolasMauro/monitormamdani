module Sources
  # Kalshi public market data: no key. Prices come as dollar strings (0.0000-1.0000).
  module Kalshi
    BASE = "https://api.elections.kalshi.com/trade-api/v2".freeze
    # Series about how Mamdani governs. Campaign-era series (primary, vote share) are left out.
    SERIES = %w[
      KXNYCRENTFREEZE KXRENTFREEZEEFFECT KXNYCCHILDCARE KXUNIVERSALCHILDCARE KXNYC2KGUARANTEE
      KXNYCGROCERY KXNYCGROCERYCASE KXNYCTAXMILLIONS KXNYCTAXBILLIONS KXNYCCORPORATETAX
      KXNYSECONDHOMETAX KXNYCPROPERTYTAX KXNYCMINWAGE KXNYCAFFORDABLE KXNYCDEPTSAFETY
      KXNYCSAVINGS KXNYCSURP KXNYCDELIVERYACT KXNYCCARRIAGE KXNYCCARRIAGECOURT KXNYCAIAUDIT
      KXMAMDANIEO KXMAMDANIOUT KXMAMDANIRUN KXMAMDANIPOLL KXPERSONPRESMAM KXMAMDANIWHVISIT
      KXTRUMPMAMDANI KXNYCCOUNCILSPEAKER KXPOPCHANGENYC KXNYCFREEBUS
    ].freeze

    module_function

    def fetch
      SERIES.flat_map do |series|
        markets = []
        cursor = nil
        3.times do
          url = "#{BASE}/markets?series_ticker=#{series}&limit=200"
          url += "&cursor=#{cursor}" if cursor.present?
          data = Http.get_json(url)
          markets.concat(data.fetch("markets", []))
          cursor = data["cursor"]
          break if cursor.blank?
        end
        markets.filter_map { |m| normalize(m) }
      rescue Http::Error => e
        Rails.logger.warn("[kalshi] #{series}: #{e.message}")
        []
      end
    end

    def normalize(m)
      last = m["last_price_dollars"].presence&.to_f
      bid = m["yes_bid_dollars"].presence&.to_f
      ask = m["yes_ask_dollars"].presence&.to_f
      # Prefer the bid/ask midpoint when both exist; fall back to the last trade.
      yes = (bid && ask && ask.positive?) ? ((bid + ask) / 2.0) : last
      status = m["status"].to_s
      closed = %w[closed settled finalized determined].include?(status)
      result = m["result"].presence
      {
        source: "kalshi",
        external_id: m["ticker"],
        title: [m["title"], m["yes_sub_title"].presence&.then { |t| t unless t.casecmp?("yes") }].compact.uniq.join(" — ").squish,
        url: "https://kalshi.com/markets/#{m['event_ticker'].to_s.downcase}",
        closes_at: (Time.zone.parse(m["close_time"]) rescue nil),
        closed: closed,
        outcome: result.in?(%w[yes no]) ? result : nil,
        yes_price: yes&.round(4),
        volume: m["volume_fp"].to_f
      }
    end
  end
end
