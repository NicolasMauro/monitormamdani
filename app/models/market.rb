class Market < ApplicationRecord
  belongs_to :pledge, optional: true
  has_many :prices, -> { order(:observed_at) }, class_name: "MarketPrice", dependent: :delete_all

  scope :open_markets, -> { where(closed: false) }
  scope :resolved, -> { where(closed: true).where.not(outcome: nil) }
  scope :by_volume, -> { order(Arel.sql("COALESCE(volume, 0) DESC")) }

  def source_label = source == "kalshi" ? "Kalshi" : "Polymarket"
  def yes_percent
    return nil unless yes_price
    pct = yes_price.to_f * 100
    return "<1" if pct.positive? && pct < 0.5
    return ">99" if pct > 99.5 && pct < 100
    pct.round
  end

  # Price change in percentage points across a window. Nil when there is no older price.
  def change_since(time)
    old = prices.where(observed_at: ..time).last
    return nil unless old && yes_price
    ((yes_price - old.yes_price) * 100).round(1).to_f
  end
end
