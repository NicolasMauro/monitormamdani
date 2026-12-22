class Market < ApplicationRecord
  belongs_to :pledge, optional: true
  has_many :prices, -> { order(:observed_at) }, class_name: "MarketPrice", dependent: :delete_all

  scope :open_markets, -> { where(closed: false) }
  scope :resolved, -> { where(closed: true).where.not(outcome: nil) }
  scope :by_volume, -> { order(Arel.sql("COALESCE(volume, 0) DESC")) }

  def source_label = source == "kalshi" ? "Kalshi" : "Polymarket"
  def yes_percent = yes_price && self.class.format_pct(yes_price.to_f * 100)
  # NO is shown as 100 minus the shown YES, so the pair always adds up to 100.
  def no_percent
    yes = yes_percent
    case yes when nil then nil when "<1" then ">99" when ">99" then "<1" else 100 - yes end
  end

  # Kalshi titles often end with " — Before Jan 1, 2027" when the question already says so.
  def display_title
    head, sep, tail = title.rpartition(" — ")
    sep.present? && head.downcase.include?(tail.downcase) ? head : title
  end

  def self.format_pct(pct)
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
