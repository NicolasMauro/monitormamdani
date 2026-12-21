require "net/http"

module Sources
  module Http
    UA = "MonitorMamdani/2.0 (+https://monitormamdani.com/methodology)".freeze
    Error = Class.new(StandardError)

    module_function

    def get(url, headers: {}, timeout: 30)
      uri = URI(url)
      req = Net::HTTP::Get.new(uri)
      req["User-Agent"] = UA
      headers.each { |k, v| req[k] = v }
      res = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 10, read_timeout: timeout) { |h| h.request(req) }
      raise Error, "GET #{uri.host}#{uri.path} -> #{res.code}" unless res.is_a?(Net::HTTPSuccess)
      res
    end

    def get_json(url, headers: {}, timeout: 30) = JSON.parse(get(url, headers:, timeout:).body)

    def post_json(url, body, headers: {}, timeout: 60)
      uri = URI(url)
      req = Net::HTTP::Post.new(uri)
      req["User-Agent"] = UA
      req["Content-Type"] = "application/json"
      headers.each { |k, v| req[k] = v }
      req.body = JSON.generate(body)
      res = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: timeout) { |h| h.request(req) }
      raise Error, "POST #{uri.host}#{uri.path} -> #{res.code}: #{res.body.to_s[0, 300]}" unless res.is_a?(Net::HTTPSuccess)
      res
    end
  end
end
