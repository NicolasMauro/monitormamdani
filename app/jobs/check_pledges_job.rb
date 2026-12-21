class CheckPledgesJob < ApplicationJob
  def perform(slugs = nil)
    return Rails.logger.info("[pledges] Claude not configured") unless Claude.enabled?
    pledges = slugs ? Pledge.where(slug: slugs).to_a : PledgeChecker.due
    pledges.each do |p|
      Rails.logger.info("[pledges] #{PledgeChecker.new(p).run.inspect}")
    rescue StandardError => e
      Rails.logger.error("[pledges] #{p.slug}: #{e.class} #{e.message}")
    end
  end
end
