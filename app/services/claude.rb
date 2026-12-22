# Thin wrapper around the Claude Messages API for the two jobs that need it:
# 1. research(): a web-search call that returns prose plus the URLs it read.
# 2. structured(): a no-tools call that returns JSON matching a schema.
# Every call is logged to api_calls with its cost.
module Claude
  MODEL = "claude-opus-5-6".freeze   # needs 30-day data retention on the Anthropic org
  BETAS = ["server-side-fallback-2026-07-01"].freeze
  Error = Class.new(StandardError)

  module_function

  def client
    @client ||= Anthropic::Client.new(api_key: ENV.fetch("ANTHROPIC_API_KEY"), max_retries: 3, timeout: 600)
  end

  def enabled? = ENV["ANTHROPIC_API_KEY"].present?

  # Returns { text:, sources: [{url:, title:, page_age:}], cited_urls: [] }
  def research(purpose:, system:, prompt:, max_searches: 5, blocked_domains: nil, effort: "medium")
    tool = { type: "web_search_20260318", name: "web_search", max_uses: max_searches }
    tool[:blocked_domains] = blocked_domains if blocked_domains.present?
    messages = [{ role: "user", content: prompt }]
    text, sources, cited = +"", {}, []
    searches = 0

    4.times do # pause_turn continuation, bounded
      msg = create(system:, messages:, tools: [tool], effort:)
      ApiCall.log_anthropic!(purpose:, model: MODEL, usage: msg.usage,
                             web_searches: msg.usage.server_tool_use&.web_search_requests.to_i)
      searches += msg.usage.server_tool_use&.web_search_requests.to_i
      check_refusal!(msg)

      msg.content.each do |block|
        case block.type
        when :web_search_tool_result
          Array(block.content).each do |r|
            next unless r.respond_to?(:url)
            sources[r.url] ||= { url: r.url, title: r.title, page_age: r.try(:page_age) }
          end
        when :text
          text << block.text
          Array(block.try(:citations)).each { |c| cited << c.url if c.respond_to?(:url) }
        end
      end

      break unless msg.stop_reason == :pause_turn
      messages << { role: "assistant", content: msg.content.map(&:to_h) }
    end

    { text: text.strip, sources: sources.values, cited_urls: cited.uniq, searches: searches }
  end

  # Returns a Hash parsed from JSON that matches schema.
  def structured(purpose:, system:, prompt:, schema:, effort: "low", max_tokens: 16_000)
    2.times do
      msg = create(system:, messages: [{ role: "user", content: prompt }], effort:, max_tokens:,
                   output_format: { type: "json_schema", schema: schema })
      ApiCall.log_anthropic!(purpose:, model: MODEL, usage: msg.usage)
      check_refusal!(msg)
      next if msg.stop_reason.to_s == "schema_enforcement_failed"
      raise Error, "output cut off (max_tokens)" if msg.stop_reason == :max_tokens

      json = msg.content.select { |b| b.type == :text }.map(&:text).join
      return JSON.parse(json)
    rescue JSON::ParserError
      next
    end
    raise Error, "no valid JSON after 2 tries (#{purpose})"
  end

  # Long-form writing, streamed so a long answer cannot hit an HTTP timeout.
  def write(purpose:, system:, prompt:, effort: "high", max_tokens: 32_000)
    params = base_params(system:, messages: [{ role: "user", content: prompt }], effort:, max_tokens:)
    stream = client.beta.messages.stream(**params)
    stream.text.each { |_| }
    msg = stream.accumulated_message
    ApiCall.log_anthropic!(purpose:, model: MODEL, usage: msg.usage)
    check_refusal!(msg)
    raise Error, "output cut off (max_tokens)" if msg.stop_reason == :max_tokens
    msg.content.select { |b| b.type == :text }.map(&:text).join.strip
  end

  def create(system:, messages:, effort:, tools: nil, max_tokens: 16_000, output_format: nil)
    params = base_params(system:, messages:, effort:, max_tokens:, output_format:)
    params[:tools] = tools if tools
    client.beta.messages.create(**params)
  end

  def base_params(system:, messages:, effort:, max_tokens:, output_format: nil)
    output_config = { effort: effort }
    output_config[:format] = output_format if output_format
    {
      model: MODEL,
      max_tokens: max_tokens,
      betas: BETAS,
      system_: [{ type: "text", text: system, cache_control: { type: "ephemeral" } }],
      messages: messages,
      output_config: output_config,
      request_options: { extra_body: { fallbacks: "default" } }
    }
  end

  def check_refusal!(msg)
    return unless msg.stop_reason == :refusal
    raise Error, "Claude declined: #{msg.stop_details&.explanation}"
  end
end
