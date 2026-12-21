# Checks one pledge against the web and the Mayor's Office press releases, then updates its
# status and evidence. Fully automatic (Nicolas, 2026-12-21), so the guard rails live in code:
# - every new evidence item must cite a URL that the research step actually read;
# - a status change needs at least one cited evidence item;
# - every change is kept as a dated PledgeUpdate with status_from/status_to, shown on the site.
class PledgeChecker
  PRIMARY_SOURCES = %w[nyc.gov council.nyc.gov legistar.council.nyc.gov nysenate.gov assembly.state.ny.us
                       governor.ny.gov comptroller.nyc.gov ibo.nyc.gov rentguidelinesboard.cityofnewyork.us
                       mta.info].freeze

  SYSTEM = <<~PROMPT.freeze
    You are the fact-checker for Monitor Mamdani, a nonpartisan public tracker of the promises
    New York City Mayor Zohran Mamdani made in his 2025 campaign. He took office on January 1, 2026.

    Your job: find what has actually happened on one promise, as of today, from reliable sources.
    Report facts, not opinions. Prefer primary sources: nyc.gov press releases and executive orders,
    City Council legislation (council.nyc.gov, legistar), the state legislature, the Rent Guidelines
    Board, the MTA, the Comptroller and the Independent Budget Office. Use established news outlets
    for context and for events that primary sources do not cover. Do not use partisan advocacy sites,
    social media posts or other trackers as evidence.

    Status scale:
    - not_started: no concrete public action yet. Statements of intent alone do not count.
    - in_progress: concrete steps: a bill introduced, money in a budget, a pilot, an agency created, an executive order.
    - partially_kept: part of the promise is delivered (for example a pilot on some routes, or a smaller version).
    - kept: delivered as promised.
    - stalled: work started, then stopped, was blocked (court, state, Council) or has no movement for months.
    - broken: the administration dropped it, reversed it, or did the opposite.
    Many promises need Albany (state law) or the Rent Guidelines Board. Say so when that is the blocker,
    and judge the mayor's own actions, not the outcome alone.
  PROMPT

  SCHEMA = {
    type: "object",
    additionalProperties: false,
    required: %w[status status_summary new_evidence],
    properties: {
      status: { type: "string", enum: Pledge::STATUSES.keys },
      status_summary: { type: "string", description: "2 to 4 plain sentences: where the promise stands and why this status. Dates where known." },
      new_evidence: {
        type: "array",
        description: "Dated events that are not already in the known evidence list. Newest first. At most 5.",
        items: {
          type: "object",
          additionalProperties: false,
          required: %w[occurred_on headline body source_url source_name],
          properties: {
            occurred_on: { type: "string", description: "YYYY-MM-DD, the day the event happened" },
            headline: { type: "string", description: "Under 110 characters, plain, factual" },
            body: { type: "string", description: "1 to 3 sentences" },
            source_url: { type: "string", description: "Exactly one of the URLs listed as read in the research" },
            source_name: { type: "string", description: "Publisher, for example NYC Mayor's Office or The City" }
          }
        }
      }
    }
  }.freeze

  def self.due(limit: 5)
    with_news = Pledge.all.select { |p| p.press_releases.where("press_releases.created_at > ?", p.last_checked_at || Time.at(0)).exists? }
    oldest = Pledge.order(Arel.sql("last_checked_at IS NOT NULL, last_checked_at ASC")).limit(2).to_a
    (with_news + oldest).uniq.first(limit)
  end

  def initialize(pledge)
    @pledge = pledge
  end

  def run
    research = Claude.research(purpose: "pledge:#{@pledge.slug}", system: SYSTEM, prompt: research_prompt,
                               max_searches: 5, blocked_domains: blocked_domains)
    read_urls = research[:sources].map { _1[:url] } + press_context.map(&:url)
    decision = Claude.structured(purpose: "pledge-decision:#{@pledge.slug}", system: SYSTEM,
                                 prompt: decision_prompt(research, read_urls), schema: SCHEMA)
    apply!(decision, read_urls.to_set)
  end

  private

  def research_prompt
    <<~P
      Today is #{Date.current.strftime('%B %-d, %Y')}.

      Promise: #{@pledge.title}
      What was promised: #{@pledge.pledge_text}
      Current status on our site: #{@pledge.status} (#{@pledge.status_summary.presence || 'no summary yet'})

      Evidence we already have (do not repeat it):
      #{known_evidence}

      Recent Mayor's Office releases that mention this promise:
      #{press_context.map { |r| "- #{r.published_on} #{r.title} (#{r.url})\n  #{r.body_text.to_s[0, 900]}" }.join("\n").presence || '- none'}

      Search the web for the newest concrete actions on this promise, especially anything since
      #{(@pledge.last_checked_at || 1.month.ago).to_date}. Then write a short factual brief: what happened,
      when, and which source says so. Name the source URL for each fact.
    P
  end

  def decision_prompt(research, read_urls)
    <<~P
      Today is #{Date.current.iso8601}. Promise: #{@pledge.title}. What was promised: #{@pledge.pledge_text}
      Current status: #{@pledge.status}.

      Known evidence (already on the site, do not add again):
      #{known_evidence}

      Research brief:
      #{research[:text]}

      URLs that were actually read (source_url must be one of these, copied exactly):
      #{read_urls.uniq.map { "- #{_1}" }.join("\n")}

      Decide the status now and list only new dated evidence. Keep the current status unless the
      evidence supports a change. If nothing new happened, return an empty new_evidence list.
    P
  end

  def known_evidence
    @pledge.updates.limit(15).map { |u| "- #{u.occurred_on} #{u.headline} (#{u.source_url})" }.join("\n").presence || "- none"
  end

  def press_context
    @press_context ||= @pledge.press_releases.limit(6).to_a
  end

  def blocked_domains
    %w[mamdanitracker.nyc reviewmamdani.com themamdanimeter.com cityhallpromises.com mamdanimonitor.com
       mamdanimeter.live monitormamdani.com]
  end

  def apply!(decision, read_urls)
    evidence = Array(decision["new_evidence"]).select do |e|
      date = Date.iso8601(e["occurred_on"]) rescue nil
      read_urls.include?(e["source_url"]) && date && date <= Date.current && date >= Date.new(2025, 6, 1)
    end

    old_status = @pledge.status
    new_status = decision["status"]
    new_status = old_status if new_status != old_status && evidence.empty? && @pledge.updates.none?

    Pledge.transaction do
      evidence.sort_by { _1["occurred_on"] }.each do |e|
        @pledge.updates.where(status_to: nil).find_or_create_by!(source_url: e["source_url"]) do |u|
          u.occurred_on = Date.iso8601(e["occurred_on"])
          u.headline = e["headline"].to_s.squish[0, 160]
          u.body = e["body"].to_s.squish
          u.source_name = e["source_name"].to_s.squish[0, 80]
        end
      end

      # The first rating is not news: it sets the status without a dated "changed" entry.
      if new_status != old_status && @pledge.last_checked_at.present?
        latest = evidence.max_by { _1["occurred_on"] } || {}
        @pledge.updates.create!(
          occurred_on: Date.current, headline: "Status changed: #{Pledge::STATUSES[old_status][:label]} → #{Pledge::STATUSES[new_status][:label]}",
          body: decision["status_summary"], source_url: latest["source_url"] || @pledge.updates.first&.source_url || @pledge.pledge_source_url,
          source_name: latest["source_name"] || "Monitor Mamdani review", status_from: old_status, status_to: new_status
        )
        @pledge.status_changed_on = Date.current
      end

      @pledge.update!(status: new_status, status_summary: decision["status_summary"], last_checked_at: Time.current)
    end
    { slug: @pledge.slug, status: new_status, changed: new_status != old_status, evidence: evidence.size }
  end
end
