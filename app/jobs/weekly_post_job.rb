class WeeklyPostJob < ApplicationJob
  def perform
    return Rails.logger.info("[weekly] Claude not configured") unless Claude.enabled?
    post = WeeklyPostWriter.new.run
    Rails.logger.info("[weekly] published #{post.slug}: #{post.title}")
    changed = PledgeUpdate.includes(:pledge).where(occurred_on: post.week_start..post.week_end).map { "/promises/#{_1.pledge.slug}" }
    IndexNow.ping(["/weekly/#{post.slug}", "/weekly", "/", "/feed.xml"] + changed)
  end
end
