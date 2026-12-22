module ApplicationHelper
  def status_badge(status)
    tag.span(Pledge::STATUSES.fetch(status)[:label], class: "badge s-#{status.dasherize}")
  end

  def markdown(text)
    renderer = Redcarpet::Render::HTML.new(link_attributes: { rel: "noopener", target: "_blank" }, safe_links_only: true, with_toc_data: true)
    html = Redcarpet::Markdown.new(renderer, autolink: true, tables: true, strikethrough: true, no_intra_emphasis: true).render(text.to_s)
    # Internal links open in the same tab.
    html.gsub(%r{<a href="/([^"]*)" rel="noopener" target="_blank">}) { %(<a href="/#{Regexp.last_match(1)}">) }.html_safe
  end

  def compact_number(n)
    return "–" if n.nil?
    number_to_human(n, units: { thousand: "K", million: "M", billion: "B" }, format: "%n%u", precision: 3, significant: true)
  end

  def pts(change)
    return tag.span("–", class: "muted") if change.nil?
    cls = change.positive? ? "up" : (change.negative? ? "down" : "muted")
    tag.span(format("%+.1f pts", change), class: cls)
  end

  def pct_change(now, before)
    return nil if now.nil? || before.to_i.zero?
    ((now - before) * 100.0 / before).round(1)
  end

  def host_of(url) = (URI(url).host.to_s.sub(/\Awww\./, "") rescue url)

  def date_long(d) = d&.strftime("%B %-d, %Y")
  def date_short(d) = d&.strftime("%b %-d")
end
