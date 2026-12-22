class SeoController < ApplicationController
  def sitemap
    @urls = [["/", Pledge.maximum(:updated_at)], ["/promises", Pledge.maximum(:updated_at)], ["/weekly", WeeklyPost.maximum(:updated_at)],
             ["/markets", Market.maximum(:updated_at)], ["/city-hall", PressRelease.maximum(:created_at)], ["/311", Snapshot.where(kind: "nyc311").maximum(:updated_at)],
             ["/social", Snapshot.where(kind: "social").maximum(:updated_at)], ["/methodology", nil], ["/about", nil], ["/contact", nil], ["/privacy", nil]]
    @urls += Pledge.ordered.map { |p| ["/promises/#{p.slug}", p.updated_at] }
    @urls += WeeklyPost.published.map { |p| ["/weekly/#{p.slug}", p.updated_at] }
  end

  def feed
    @posts = WeeklyPost.published.limit(30)
  end

  def robots
    render plain: <<~TXT
      User-agent: *
      Allow: /
      Disallow: /admin
      Disallow: /subscribe

      Sitemap: #{SITE_URL}/sitemap.xml
    TXT
  end

  def llms
    lines = ["# Monitor Mamdani", "", "> Nonpartisan tracker of New York City Mayor Zohran Mamdani's campaign promises, with dated evidence and sources, City Hall press releases, prediction markets, 311 data and short-form video data. Built by the Virlo Team (#{VIRLO_URL}).", "",
             "- [All promises](#{SITE_URL}/promises): status of each promise", "- [Methodology](#{SITE_URL}/methodology)", "- [Weekly recaps](#{SITE_URL}/weekly)", "", "## Promises"]
    lines += Pledge.ordered.map { |p| "- [#{p.title}](#{SITE_URL}/promises/#{p.slug}): #{p.status_label}. #{p.status_summary.to_s.truncate(200)}" }
    lines += ["", "## Weekly recaps"] + WeeklyPost.published.limit(12).map { |p| "- [#{p.title}](#{SITE_URL}/weekly/#{p.slug})" }
    render plain: lines.join("\n")
  end
end
