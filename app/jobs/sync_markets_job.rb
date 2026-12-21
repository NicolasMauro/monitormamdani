class SyncMarketsJob < ApplicationJob
  def perform = MarketSync.run
end
