# The scrolling bar at the top of every page. Leads with the markets that moved most in 24 hours,
# each tied to a piece of content (a promise update, a City Hall release or a top video), then mixes
# in recent news, videos and promise changes. Built from the database; cached by the controller.
class Ticker
  STOP = %w[will mamdani zohran before after during between york city mayor nyc the and for with than
            become becomes law rate from into that this have does what when which new jan feb mar apr may jun
            jul aug sep oct nov dec 2025 2026 2027 2028 2029 2030 more less any all his her its out].to_set.freeze

  def self.items = new.items

  def items
    out = movers.map { |m| mover_item(m) }
    out += PressRelease.where.not(kind: "transcript").recent.limit(3).map do |r|
      { "kind" => "news", "text" => r.title, "url" => r.url, "label" => "City Hall" }
    end
    out += top_videos.first(3).map do |v|
      { "kind" => "video", "text" => "#{compact(v["views"])} views · @#{v["creator"].to_s.delete_prefix("@")}: #{v["caption"].to_s.squish.truncate(70)}", "url" => v["url"], "label" => v["platform"].to_s.capitalize }
    end
    out += PledgeUpdate.includes(:pledge).recent.limit(2).map do |u|
      { "kind" => "promise", "text" => "#{u.pledge.title}: #{u.headline}", "url" => "/promises/#{u.pledge.slug}", "label" => "Promise" }
    end
    out
  end

  private

  # Top 3 by absolute 24h change (at least 0.5 pts); falls back to the most-traded markets.
  def movers
    markets = Market.open_markets.includes(:pledge).where.not(yes_price: nil).to_a
    since = 24.hours.ago
    ids = markets.map(&:id)
    # Baseline: the last price at or before 24 hours ago; for newer markets, the first price since then.
    before = MarketPrice.where(market_id: ids, observed_at: ..since).order(:observed_at).pluck(:market_id, :yes_price).to_h
    first_since = MarketPrice.where(market_id: ids, observed_at: since..).order(observed_at: :desc).pluck(:market_id, :yes_price).to_h
    scored = markets.filter_map do |m|
      old = before[m.id] || first_since[m.id]
      next unless old
      change = ((m.yes_price - old) * 100).round(1).to_f
      [m, change] if change.abs >= 0.5
    end
    top = scored.sort_by { |_, c| -c.abs }.first(3)
    return top if top.any?
    # No real move today: show the most-traded markets about a promise or the mayor, without long shots.
    Market.open_markets.includes(:pledge).where(yes_price: 0.03..0.97).by_volume.to_a
          .sort_by.with_index { |m, i| [m.pledge_id ? 0 : 1, i] }
          .select { |m| m.pledge_id || m.title.match?(/mamdani/i) || related_for(m) }.first(3).map { [_1, nil] }
  end

  def mover_item((m, change))
    { "kind" => "market", "label" => m.source_label, "text" => "#{m.display_title} #{m.yes_percent}% YES", "url" => m.url,
      "change" => change, "related" => related_for(m) }
  end

  # A piece of content about the same subject as the market.
  def related_for(m)
    (@related_cache ||= {}).fetch(m.id) { @related_cache[m.id] = find_related(m) }
  end

  def find_related(m)
    if m.pledge && (u = m.pledge.updates.first)
      return { "label" => "Promise", "text" => u.headline, "url" => "/promises/#{m.pledge.slug}" }
    end
    words = keywords(m.title)
    return nil if words.empty?
    press = PressRelease.where(published_on: 14.days.ago.to_date..).recent.limit(150).to_a
    candidates = press.map { |r| [score(words, r.title), { "label" => "City Hall", "text" => r.title, "url" => r.url }] } +
                 top_videos.map { |v| [score(words, v["caption"]), { "label" => "Video", "text" => "@#{v["creator"].to_s.delete_prefix("@")}: #{v["caption"].to_s.squish.truncate(60)}", "url" => v["url"] }] } +
                 pledges.map { |pl| [score(words, pl.title), { "label" => "Promise", "text" => (pl.updates.first&.headline || pl.title), "url" => "/promises/#{pl.slug}" }] }
    best = candidates.max_by(&:first)
    best && best.first >= [2, words.size].min ? best.last : (m.pledge && { "label" => "Promise", "text" => m.pledge.title, "url" => "/promises/#{m.pledge.slug}" })
  end

  # Words of 4+ letters minus stop words, cut to a stem ("taxes" -> "tax") so plural and singular match.
  def keywords(text) = text.downcase.scan(/[a-z]+/).reject { |w| w.size < 4 || STOP.include?(w) }.map { stem(_1) }.uniq
  def stem(w) = w.sub(/(ies|es|s|ing|ed)\z/, "")[0, 7]
  def score(words, text) = (t = text.to_s.downcase).empty? ? 0 : words.count { |w| t.match?(/\b#{Regexp.escape(w)}/) }

  def pledges = @pledges ||= Pledge.includes(:updates).to_a
  def top_videos = @top_videos ||= Array(Snapshot.latest("social")&.data&.dig("week", "top_videos"))

  def compact(n) = ActiveSupport::NumberHelper.number_to_human(n.to_i, units: { thousand: "K", million: "M", billion: "B" }, format: "%n%u", precision: 2, significant: true)
end
