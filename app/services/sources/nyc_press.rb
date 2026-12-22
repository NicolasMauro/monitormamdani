module Sources
  # Mayor's Office press releases, transcripts and executive orders, read from the nyc.gov sitemap.
  # The news list page renders in the browser, but the sitemap and each release page are plain HTML.
  module NycPress
    SITEMAPS = %w[
      https://www.nyc.gov/content/nycgov.sitemap.mayors-office-nycgov-sitemap.xml
      https://www.nyc.gov/content/nycgov.sitemap.mayors-office-nycgov-sitemap-2.xml
    ].freeze
    PATH = %r{https://www\.nyc\.gov/mayors-office/news/(\d{4})/(\d{2})/[a-z0-9-]+}

    module_function

    # URLs of releases from the given months, newest first.
    def urls(months: [Date.current, Date.current.prev_month])
      wanted = months.map { |d| d.strftime("%Y/%m") }
      SITEMAPS.flat_map do |sm|
        body = Http.get(sm, timeout: 90).body
        body.to_enum(:scan, PATH).map { m = Regexp.last_match; [m[1], m[2], m[0]] }
      end.filter_map { |y, m, url| url if wanted.include?("#{y}/#{m}") }.uniq.sort.reverse
    end

    def fetch_release(url)
      html = Http.get(url, headers: { "Accept" => "text/html" }).body
      doc = Nokogiri::HTML(html)
      title = doc.at('meta[property="og:title"]')&.[]("content").presence || doc.at("title")&.text.to_s.sub(/ - NYC Mayor.*\z/, "")
      published = doc.at('meta[property="og:article:published_time"]')&.[]("content")
      date = (Date.parse(published) rescue nil) || url[%r{/news/(\d{4})/(\d{2})/}] && Date.new($1.to_i, $2.to_i, 1)
      doc.css("script, style, nav, header, footer, noscript").remove
      main = doc.at("main") || doc.at("body")
      text = main&.text.to_s.gsub(/\s+/, " ").strip
      {
        url: url,
        title: CGI.unescapeHTML(title.to_s).squish,
        published_on: date,
        kind: kind_for(url, title),
        body_text: text[0, 60_000]
      }
    end

    def kind_for(url, title)
      return "transcript" if url.include?("/transcript-") || title.to_s.start_with?("Transcript")
      return "executive_order" if title.to_s.match?(/executive order/i)
      "release"
    end
  end
end
