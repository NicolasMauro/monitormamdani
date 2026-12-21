module Sources
  # NYC Open Data (Socrata). 311 service requests: dataset erm2-nwe9.
  module NycOpenData
    BASE = "https://data.cityofnewyork.us/resource".freeze
    SR = "erm2-nwe9".freeze

    module_function

    # 311 numbers for the 7 days that end on `ending` (inclusive), plus the 7 days before and the same week a year ago.
    def three11(ending: Date.current - 1)
      this_week = (ending - 6)..ending
      prev_week = (ending - 13)..(ending - 7)
      last_year = (this_week.first - 364)..(this_week.last - 364)
      {
        "period" => { "from" => this_week.first.iso8601, "to" => this_week.last.iso8601 },
        "total" => count(this_week),
        "total_prev_week" => count(prev_week),
        "total_last_year" => count(last_year),
        "top_types" => top_types(this_week),
        "top_types_prev_week" => top_types(prev_week, limit: 25).to_h { |r| [r["type"], r["count"]] },
        "by_borough" => by_borough(this_week),
        "source_url" => "https://data.cityofnewyork.us/Social-Services/311-Service-Requests-from-2010-to-Present/erm2-nwe9"
      }
    end

    def count(range)
      rows = query("$select=count(*) AS n&$where=#{where(range)}")
      rows.first&.fetch("n", 0).to_i
    end

    def top_types(range, limit: 12)
      query("$select=complaint_type, count(*) AS n&$where=#{where(range)}&$group=complaint_type&$order=n DESC&$limit=#{limit}")
        .map { |r| { "type" => r["complaint_type"], "count" => r["n"].to_i } }
    end

    def by_borough(range)
      query("$select=borough, count(*) AS n&$where=#{where(range)}&$group=borough&$order=n DESC")
        .reject { |r| r["borough"].blank? || r["borough"] == "Unspecified" }
        .to_h { |r| [r["borough"].titleize, r["n"].to_i] }
    end

    def where(range)
      "created_date between '#{range.first.iso8601}T00:00:00' and '#{range.last.iso8601}T23:59:59'"
    end

    def query(soql)
      url = "#{BASE}/#{SR}.json?#{URI.encode_www_form_component(soql).gsub('%3D', '=').gsub('%26', '&')}"
      Http.get_json(url, timeout: 90)
    end
  end
end
