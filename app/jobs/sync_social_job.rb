class SyncSocialJob < ApplicationJob
  def perform
    return Rails.logger.info("[social] Virlo not configured") unless Sources::Virlo.enabled?
    Snapshot.record!("social", Sources::Virlo.snapshot)
  end
end
