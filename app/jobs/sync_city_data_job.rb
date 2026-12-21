class SyncCityDataJob < ApplicationJob
  def perform = Snapshot.record!("nyc311", Sources::NycOpenData.three11)
end
