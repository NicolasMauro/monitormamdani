class PagesController < ApplicationController
  def home
    @pledges = Pledge.ordered.to_a
    @counts = Pledge.status_counts
    @recent_updates = PledgeUpdate.includes(:pledge).recent.limit(8)
    @latest_post = WeeklyPost.published.first
    # Markets about a promise come first; long-shot markets about the mayor's future fill the rest.
    @markets = (Market.open_markets.where.not(pledge_id: nil).by_volume.limit(6).to_a +
                Market.open_markets.where(pledge_id: nil).by_volume.limit(6).to_a).first(6)
    @three11 = Snapshot.latest("nyc311")
    @social = Snapshot.latest("social")
    @press = PressRelease.where.not(kind: "transcript").recent.limit(6)
    @last_checked = Pledge.maximum(:last_checked_at)
    meta title: "Mamdani Tracker: Every Promise, Tracked Daily | Monitor Mamdani",
         description: "Live tracker of NYC Mayor Zohran Mamdani's campaign promises: status of each pledge with sources, City Hall actions, prediction markets, 311 data and a weekly recap.",
         canonical: "/", json_ld: [JsonLd.website, JsonLd.organization, JsonLd.dataset_home(@pledges)]
  end

  def methodology
    meta title: "Methodology: How Monitor Mamdani Tracks Promises", description: "How Monitor Mamdani collects sources, rates each of Mayor Mamdani's promises, uses AI with citations, and corrects mistakes. Data sources and update schedule."
  end

  def about
    meta title: "About Monitor Mamdani and the Virlo Team", description: "Monitor Mamdani is a nonpartisan tracker of NYC Mayor Zohran Mamdani's promises, built and run by the Virlo Team, the short-form video intelligence company.",
         json_ld: [JsonLd.organization, JsonLd.about_page]
  end
end
