# Schema.org objects for each page type. Author of every article is the Virlo Team.
module JsonLd
  module_function

  def author
    { "@type" => "Organization", "name" => "Virlo Team", "url" => "#{SITE_URL}/about",
      "parentOrganization" => { "@type" => "Organization", "name" => "Virlo", "url" => VIRLO_URL } }
  end

  def organization
    { "@context" => "https://schema.org", "@type" => "Organization", "@id" => "#{VIRLO_URL}/#organization",
      "name" => "Virlo", "url" => VIRLO_URL, "logo" => "#{VIRLO_URL}/logo.png",
      "description" => "Short-form video intelligence for TikTok, YouTube Shorts and Instagram Reels.",
      "sameAs" => [VIRLO_DEV_URL] }
  end

  def publisher = { "@type" => "Organization", "name" => "Virlo", "url" => VIRLO_URL, "logo" => { "@type" => "ImageObject", "url" => "#{VIRLO_URL}/logo.png" } }

  def website
    { "@context" => "https://schema.org", "@type" => "WebSite", "name" => SITE_NAME, "alternateName" => "Mamdani Tracker",
      "url" => SITE_URL, "publisher" => publisher }
  end

  def dataset_home(pledges)
    { "@context" => "https://schema.org", "@type" => "Dataset",
      "name" => "Mayor Zohran Mamdani campaign promise tracker",
      "description" => "Status and dated evidence for #{pledges.size} campaign promises of New York City Mayor Zohran Mamdani, checked daily against primary sources.",
      "url" => "#{SITE_URL}/promises", "creator" => author, "isAccessibleForFree" => true,
      "dateModified" => (Pledge.maximum(:updated_at) || Time.current).iso8601,
      "spatialCoverage" => "New York City", "temporalCoverage" => "2026-01-01/..",
      "license" => "https://creativecommons.org/licenses/by/4.0/" }
  end

  def item_list(pledges)
    { "@context" => "https://schema.org", "@type" => "ItemList", "name" => "Mayor Mamdani's campaign promises",
      "itemListElement" => pledges.each_with_index.map { |p, i| { "@type" => "ListItem", "position" => i + 1, "url" => "#{SITE_URL}/promises/#{p.slug}", "name" => p.title } } }
  end

  def pledge_article(p)
    { "@context" => "https://schema.org", "@type" => "Article", "headline" => "Mamdani's promise: #{p.title}",
      "description" => p.status_summary.presence || p.pledge_text, "author" => author, "publisher" => publisher,
      "datePublished" => p.created_at.iso8601, "dateModified" => (p.last_checked_at || p.updated_at).iso8601,
      "mainEntityOfPage" => "#{SITE_URL}/promises/#{p.slug}", "about" => { "@type" => "Person", "name" => "Zohran Mamdani", "jobTitle" => "Mayor of New York City" },
      "citation" => p.updates.first(10).map(&:source_url).uniq }
  end

  def weekly_article(post)
    { "@context" => "https://schema.org", "@type" => "NewsArticle", "headline" => post.title, "description" => post.description,
      "author" => author, "publisher" => publisher, "datePublished" => post.published_at.iso8601,
      "dateModified" => post.updated_at.iso8601, "mainEntityOfPage" => "#{SITE_URL}/weekly/#{post.slug}",
      "about" => { "@type" => "Person", "name" => "Zohran Mamdani" }, "citation" => Array(post.sources).first(25),
      "isBasedOn" => "#{SITE_URL}/methodology" }
  end

  def faq(items)
    { "@context" => "https://schema.org", "@type" => "FAQPage",
      "mainEntity" => items.map { |q, a| { "@type" => "Question", "name" => q, "acceptedAnswer" => { "@type" => "Answer", "text" => a } } } }
  end

  def about_page
    { "@context" => "https://schema.org", "@type" => "AboutPage", "name" => "About Monitor Mamdani", "url" => "#{SITE_URL}/about", "publisher" => publisher }
  end

  def contact_page
    { "@context" => "https://schema.org", "@type" => "ContactPage", "name" => "Contact Monitor Mamdani", "url" => "#{SITE_URL}/contact", "publisher" => publisher }
  end

  def breadcrumbs(items)
    { "@context" => "https://schema.org", "@type" => "BreadcrumbList",
      "itemListElement" => ([["Home", "/"]] + items).each_with_index.map { |(name, path), i| { "@type" => "ListItem", "position" => i + 1, "name" => name, "item" => "#{SITE_URL}#{path}" } } }
  end
end
