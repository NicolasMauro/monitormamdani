class SyncPressJob < ApplicationJob
  def perform = PressSync.run
end
