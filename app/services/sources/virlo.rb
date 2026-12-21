module Sources
  # Virlo API v1 (https://dev.virlo.ai/docs). One recurring Content Research Agent on Smart refresh
  # with Data Intelligence collects short-form videos about the mayor; tracked creators follow his
  # own accounts. Reading results is free; runs and checks are billed to the Virlo account.
  module Virlo
    BASE = "https://api.virlo.ai/v1".freeze
    AGENT_INTENT = "Monitor short-form videos about NYC Mayor Zohran Mamdani's administration, " \
                   "policies, promises and public reaction, for a public accountability tracker, " \
                   "not campaign-era 2025 election coverage or unrelated people named Mamdani.".freeze

    module_function

    def key = ENV.fetch("VIRLO_API_KEY")
    def enabled? = ENV["VIRLO_API_KEY"].present? && ENV["VIRLO_AGENT_ID"].present?
    def headers = { "Authorization" => "Bearer #{key}", "Accept" => "application/json" }

    def get(path, params = {})
      qs = params.compact.any? ? "?#{URI.encode_www_form(params.compact)}" : ""
      Http.get_json("#{BASE}#{path}#{qs}", headers:, timeout: 60).fetch("data")
    end

    def post(path, body)
      res = Http.post_json("#{BASE}#{path}", body, headers:)
      ApiCall.log_virlo!(purpose: "virlo #{path}", cost_header: res["X-Cost"])
      JSON.parse(res.body).fetch("data")
    end

    # One-time setup. Billed: each run is 150 credits (50 + Data Intelligence), at most 15 runs in 30 days.
    def create_agent!(keywords:)
      post("/agents", {
        is_recurring: true, cadence: "auto", name: "Monitor Mamdani",
        intent: AGENT_INTENT, keywords: keywords, platforms: %w[tiktok youtube instagram],
        data_intelligence_enabled: true, english_only: true
      })
    end

    def suggest_keywords
      res = Http.post_json("#{BASE}/agents/suggest-keywords",
                           { intent: AGENT_INTENT, topic_hint: "Mayor Zohran Mamdani", use_web_grounding: true }, headers:)
      JSON.parse(res.body).fetch("data")
    end

    # One-time setup. Billed: 15 credits now, then 15 per check.
    def track_creator!(platform:, handle:, cadence: "weekly")
      post("/tracking/creators", { platform:, handle:, scrape_cadence: cadence })
    end

    # Everything the site shows about short-form video, for one day. All reads are free.
    def snapshot(since: 7.days.ago.to_date)
      agent_id = ENV.fetch("VIRLO_AGENT_ID")
      summary = get("/agents/#{agent_id}/summary")
      week = get("/agents/#{agent_id}/videos", start_date: since.iso8601, order_by: "views", limit: 50)
      organic = Array(week["videos"]).reject { |v| v["is_paid"] }
      on_brief = organic.reject { |v| v.dig("intent_match", "matches") == false }
      trends = (get("/agents/#{agent_id}/trends/latest") rescue nil)
      outliers = (get("/agents/#{agent_id}/creators/outliers", limit: 10) rescue nil)

      {
        "agent" => summary.slice("finalized", "stage", "counts", "analysis_summary", "generated_at").merge("run" => summary["run"]&.slice("status", "completed_at", "total_videos")),
        "week" => {
          "since" => since.iso8601,
          "videos" => week["total"],
          "views" => on_brief.sum { |v| v["views"].to_i },
          "by_platform" => on_brief.group_by { |v| v["platform"] }.transform_values(&:size),
          "top_videos" => on_brief.first(12).map { |v| video_row(v) },
          "topics" => on_brief.filter_map { |v| v.dig("intelligence", "primary_topic") }.tally.sort_by { -_2 }.first(10).to_h
        },
        "top_trends" => Array(summary["top_trends"]).first(5),
        "trends" => Array(trends.is_a?(Hash) ? trends["trends"] : trends).first(6).map { |t| t.slice("name", "description", "status", "momentum", "video_count") },
        "top_creators" => Array(outliers.is_a?(Hash) ? (outliers["creators"] || outliers["outliers"]) : outliers).first(8).map { |c| c.slice("username", "platform", "followers", "weighted_score", "profile_url") },
        "official_accounts" => tracked_accounts
      }
    end

    def tracked_accounts
      ENV["VIRLO_TRACKED_CREATOR_IDS"].to_s.split(",").map(&:strip).reject(&:blank?).filter_map do |id|
        c = get("/tracking/creators/#{id}")
        c.slice("platform", "platform_handle", "profile_url", "display_name", "latest_followers",
                "latest_total_views", "latest_total_videos", "followers_gained", "growth_rate", "last_scraped_at")
      rescue Http::Error => e
        Rails.logger.warn("[virlo] tracked #{id}: #{e.message}")
        nil
      end
    end

    def video_row(v)
      {
        "url" => v["url"], "platform" => v["platform"], "views" => v["views"].to_i, "likes" => v["likes"].to_i,
        "comments" => v["comments"].to_i, "shares" => v["shares"].to_i, "published" => v["publish_date"],
        "creator" => v.dig("author", "username"), "followers" => v.dig("author", "followers"),
        "caption" => v["description"].to_s.squish[0, 220], "thumbnail" => v["thumbnail_url"],
        "topic" => v.dig("intelligence", "primary_topic"), "format" => v.dig("intelligence", "content_format")
      }
    end
  end
end
