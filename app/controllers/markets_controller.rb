class MarketsController < ApplicationController
  def index
    @open = Market.open_markets.includes(:pledge).by_volume.to_a
    @resolved = Market.resolved.order(closes_at: :desc).limit(30)
    meta title: "Mamdani Prediction Markets: Live Odds from Kalshi and Polymarket",
         description: "What traders expect Mayor Mamdani to deliver: live Kalshi and Polymarket odds on the rent freeze, child care, taxes, grocery stores and more, with weekly changes."
  end
end
