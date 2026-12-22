class ApiCall < ApplicationRecord
  # USD per million tokens and per search, from the Claude and Virlo price lists (2026-12).
  ANTHROPIC_PRICES = { "claude-opus-5-6" => [4.0, 20.0] }.freeze
  WEB_SEARCH_USD = 0.01

  def self.log_anthropic!(purpose:, model:, usage:, web_searches: 0)
    inp, out = ANTHROPIC_PRICES.fetch(model, [4.0, 20.0])
    tokens_in = usage.input_tokens.to_i + usage.cache_creation_input_tokens.to_i
    cost = (tokens_in * inp + usage.cache_read_input_tokens.to_i * inp * 0.1 + usage.output_tokens.to_i * out) / 1_000_000.0 +
           web_searches * WEB_SEARCH_USD
    create!(provider: "anthropic", purpose: purpose, input_tokens: tokens_in, output_tokens: usage.output_tokens,
            web_searches: web_searches, cost_usd: cost)
  rescue StandardError => e
    Rails.logger.warn("[api_call] log failed: #{e.message}")
  end

  def self.log_virlo!(purpose:, cost_header:)
    create!(provider: "virlo", purpose: purpose, cost_usd: cost_header.to_f)
  end
end
