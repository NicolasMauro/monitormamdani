# Tells Bing, Yandex, Seznam, Naver and other IndexNow engines that pages changed.
# The key file is public/<KEY>.txt. Google does not use IndexNow.
module IndexNow
  KEY = "ea7c102bf67d428e8f7dc94754e1f121"
  module_function

  def ping(paths)
    return unless Rails.env.production? && SITE_URL.include?("monitormamdani.com")
    urls = paths.map { |p| p.start_with?("http") ? p : "#{SITE_URL}#{p}" }.uniq
    uri = URI("https://api.indexnow.org/indexnow")
    body = { host: URI(SITE_URL).host, key: KEY, keyLocation: "#{SITE_URL}/#{KEY}.txt", urlList: urls }.to_json
    res = Net::HTTP.post(uri, body, "Content-Type" => "application/json; charset=utf-8")
    Rails.logger.info("[indexnow] #{urls.size} urls -> #{res.code}")
  rescue => e
    Rails.logger.warn("[indexnow] #{e.class}: #{e.message}")
  end
end
