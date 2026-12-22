class MarketSync
  def self.run = new.run

  def run
    rows = safe("polymarket") { Sources::Polymarket.fetch } + safe("kalshi") { Sources::Kalshi.fetch }
    pledges = Pledge.all.to_a
    now = Time.current
    rows.each do |r|
      next if r[:yes_price].nil? && !r[:closed]
      m = Market.find_or_initialize_by(source: r[:source], external_id: r[:external_id])
      m.assign_attributes(r.slice(:title, :url, :closes_at, :closed, :outcome, :yes_price, :volume).merge(last_seen_at: now))
      m.pledge ||= PledgeMatcher.pledge_for(m.title, pledges)
      m.save!
      m.prices.create!(observed_at: now, yes_price: r[:yes_price], volume: r[:volume]) if r[:yes_price] && !r[:closed]
    end
    rows.size
  end

  private

  def safe(name)
    yield
  rescue StandardError => e
    Rails.logger.error("[market_sync] #{name}: #{e.class} #{e.message}")
    []
  end
end
