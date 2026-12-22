class PressSync
  MAX_PER_RUN = 60

  def self.run(**) = new.run(**)

  def run(months: [Date.current, Date.current.prev_month])
    known = PressRelease.pluck(:url).to_set
    pledges = Pledge.all.to_a
    fresh = Sources::NycPress.urls(months:).reject { |u| known.include?(u) }.first(MAX_PER_RUN)
    fresh.each do |url|
      r = Sources::NycPress.fetch_release(url)
      next if r[:published_on].blank? || r[:title].blank?
      PressRelease.create!(r.merge(pledge_slugs: PledgeMatcher.slugs_for("#{r[:title]} #{r[:body_text]}", pledges)))
    rescue StandardError => e
      Rails.logger.warn("[press_sync] #{url}: #{e.class} #{e.message}")
    end
    fresh.size
  end

  # Re-tag every release, for example after pledge keywords change.
  def self.retag!
    pledges = Pledge.all.to_a
    PressRelease.find_each { |r| r.update_columns(pledge_slugs: PledgeMatcher.slugs_for("#{r.title} #{r.body_text}", pledges)) }
  end
end
