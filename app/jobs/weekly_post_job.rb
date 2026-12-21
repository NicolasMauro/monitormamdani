class WeeklyPostJob < ApplicationJob
  def perform
    return Rails.logger.info("[weekly] Claude not configured") unless Claude.enabled?
    post = WeeklyPostWriter.new.run
    Rails.logger.info("[weekly] published #{post.slug}: #{post.title}")
  end
end
