# Writes the Monday recap of the week before (Monday to Sunday) from data the site already holds.
# Claude may only use the numbers and links it is given; any other link is removed before publishing.
class WeeklyPostWriter
  SYSTEM = <<~PROMPT.freeze
    You write the weekly data recap for Monitor Mamdani (monitormamdani.com), a nonpartisan tracker of
    New York City Mayor Zohran Mamdani's campaign promises, built and run by the Virlo Team
    (virlo.ai, short-form video intelligence). Readers search for "Mamdani tracker" and want to know,
    fast, what changed this week and whether the mayor is keeping his promises.

    Rules:
    - Use only the facts, numbers and links in the data you get. Never invent a number, quote, date or link.
    - Every factual sentence about an event links to its source with a Markdown link, using a URL from the data.
    - Neutral, plain, specific. No praise, no attack, no predictions of your own. Prediction market prices are
      what traders think, say so.
    - Write for a reader in a hurry: lead with the 3 most important changes of the week.
    - Use the exact dates. Write numbers as digits.
    - Structure (Markdown, H2 headings, no H1): a 2-3 sentence intro; "## Promise scorecard" (status changes and
      new evidence, then the overall count); "## What City Hall announced"; "## What the markets say";
      "## What New Yorkers reported to 311"; "## What people watched" (short-form video, from Virlo data);
      "## What to watch next week" (only from scheduled items or open markets in the data).
      Skip a section if its data is empty. 900 to 1,400 words.
    - Internal links: /promises/<slug> for each promise you mention, /markets, /311, /social.
  PROMPT

  SCHEMA = {
    type: "object", additionalProperties: false, required: %w[title description body_markdown],
    properties: {
      title: { type: "string", description: "Under 65 characters. Pattern: 'Mamdani Tracker: Week of Dec 14–20, 2026 — <main news>'" },
      description: { type: "string", description: "Meta description, 140 to 158 characters, specific to this week" },
      body_markdown: { type: "string" }
    }
  }.freeze

  def initialize(week_start: Date.current.beginning_of_week - 7)
    @from = week_start
    @to = week_start + 6
  end

  def run(force: false)
    slug = WeeklyPost.slug_for(@from)
    existing = WeeklyPost.find_by(slug:)
    return existing if existing && !force

    data = gather
    out = Claude.structured(purpose: "weekly:#{slug}", system: SYSTEM, schema: SCHEMA, effort: "high", max_tokens: 32_000,
                            prompt: "Week: #{@from.strftime('%A %B %-d')} to #{@to.strftime('%A %B %-d, %Y')}.\n\nData (JSON):\n#{JSON.pretty_generate(data)}")
    allowed = data_urls(data)
    body = scrub_links(out["body_markdown"], allowed)

    post = existing || WeeklyPost.new(slug:)
    post.update!(week_start: @from, week_end: @to, title: out["title"].squish, description: out["description"].squish,
                 body_markdown: body, data: data, sources: allowed.to_a.select { _1.start_with?("http") },
                 published_at: post.published_at || Time.current)
    post
  end

  def gather
    range = @from..@to
    week_updates = PledgeUpdate.includes(:pledge).where(occurred_on: range).order(:occurred_on)
    {
      "promises" => {
        "status_counts" => Pledge.status_counts,
        "total" => Pledge.count,
        "status_changes" => week_updates.select(&:status_change?).map { |u| { "promise" => u.pledge.title, "slug" => u.pledge.slug, "from" => u.status_from, "to" => u.status_to, "why" => u.body, "source" => u.source_url } },
        "new_evidence" => week_updates.reject(&:status_change?).map { |u| { "promise" => u.pledge.title, "slug" => u.pledge.slug, "date" => u.occurred_on, "headline" => u.headline, "summary" => u.body, "source_name" => u.source_name, "url" => u.source_url } }
      },
      "city_hall" => {
        "releases_this_week" => PressRelease.between(@from, @to).count,
        "items" => PressRelease.between(@from, @to).where.not(kind: "transcript").recent.limit(25).map { |r| { "date" => r.published_on, "title" => r.title, "url" => r.url, "promises" => r.pledge_slugs } },
        "executive_orders" => PressRelease.between(@from, @to).where(kind: "executive_order").map { |r| { "date" => r.published_on, "title" => r.title, "url" => r.url } }
      },
      "markets" => {
        "biggest_moves" => Market.open_markets.to_a.filter_map { |m| c = m.change_since(@from.beginning_of_day); c && { "title" => m.title, "source" => m.source_label, "url" => m.url, "yes_now" => m.yes_percent, "change_pts" => c } }.sort_by { -_1["change_pts"].abs }.first(6),
        "top_by_volume" => Market.open_markets.by_volume.limit(6).map { |m| { "title" => m.title, "source" => m.source_label, "url" => m.url, "yes_now" => m.yes_percent } },
        "resolved_this_week" => Market.resolved.where(closes_at: @from.beginning_of_day..@to.end_of_day).map { |m| { "title" => m.title, "outcome" => m.outcome, "url" => m.url } }
      },
      "nyc311" => Snapshot.where(kind: "nyc311", taken_on: (@to + 1)..(@to + 3)).order(:taken_on).first&.data || Snapshot.latest("nyc311")&.data,
      # The Monday 7am social snapshot covers the 7 days before it, so it belongs to the week that just ended.
      "short_form_video" => Snapshot.where(kind: "social", taken_on: (@from + 1)..(@to + 1)).order(:taken_on).last&.data&.slice("week", "trends", "top_creators", "official_accounts")
    }
  end

  private

  def data_urls(data)
    urls = Set.new
    walk = ->(o) { case o when Hash then o.each_value { walk.(_1) } when Array then o.each { walk.(_1) } when String then urls << o if o.start_with?("http") end }
    walk.(data)
    urls
  end

  # Remove any Markdown link whose target is neither an internal path nor a URL from the data.
  def scrub_links(md, allowed)
    md.gsub(/\[([^\]]+)\]\(([^)\s]+)\)/) do
      text, href = Regexp.last_match(1), Regexp.last_match(2)
      href.start_with?("/") || allowed.include?(href) ? "[#{text}](#{href})" : text
    end
  end
end
