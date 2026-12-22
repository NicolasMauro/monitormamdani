class PagesController < ApplicationController
  def home
    @pledges = Pledge.ordered.to_a
    @counts = Pledge.status_counts
    @recent_updates = PledgeUpdate.includes(:pledge).recent.limit(8)
    @latest_post = WeeklyPost.published.first
    @three11 = Snapshot.latest("nyc311")
    @social = Snapshot.latest("social")
    @press = PressRelease.where.not(kind: "transcript").recent.limit(6)
    @last_checked = Pledge.maximum(:last_checked_at)
    meta title: "Monitor Mamdani | Live NYC Mayor Tracking Dashboard",
         description: "Real-time monitoring dashboard for NYC Mayor Zohran Mamdani. Track campaign promises, prediction market odds from Polymarket and Kalshi, news coverage, and viral video content.",
         canonical: "/", json_ld: [JsonLd.website, JsonLd.organization, JsonLd.dataset_home(@pledges), JsonLd.faq(@faq = Faq.items)]
  end

  def methodology
    meta title: "Methodology: How Monitor Mamdani Tracks Promises", description: "How Monitor Mamdani collects sources, rates each of Mayor Mamdani's promises, uses AI with citations, and corrects mistakes. Data sources and update schedule."
  end

  def about
    meta title: "About Monitor Mamdani and the Virlo Team", description: "Monitor Mamdani is a nonpartisan tracker of NYC Mayor Zohran Mamdani's promises, built and run by the Virlo Team, the short-form video intelligence company.",
         json_ld: [JsonLd.organization, JsonLd.about_page]
  end

  def contact
    meta title: "Contact Monitor Mamdani: Corrections and Press", description: "Contact the team behind Monitor Mamdani, the NYC mayor promise tracker. Send a correction with a source, ask a press question or report a bug.",
         json_ld: [JsonLd.organization, JsonLd.contact_page]
  end

  def privacy
    meta title: "Privacy | Monitor Mamdani", description: "What Monitor Mamdani collects: email sign-ups, cookie-free visit counts, one session cookie and server logs. How to have your data removed."
  end
end
