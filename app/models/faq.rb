# Home page FAQ. Answers are built from live data, and the same text feeds the FAQPage schema,
# so what search engines and AI answers read always matches what the page shows.
module Faq
  module_function

  TERM_START = Date.new(2026, 1, 1)
  TERM_END = Date.new(2029, 12, 31)

  def items
    pledges = Pledge.ordered.to_a
    counts = Pledge.status_counts
    label = ->(s) { Pledge::STATUSES[s][:label].downcase }
    as_of = Date.current.strftime("%B %-d, %Y")
    breakdown = counts.reject { |_, n| n.zero? }.map { |s, n| "#{n} #{label.(s)}" }.join(", ")
    days_left = [(TERM_END - Date.current).to_i, 0].max
    open_markets = Market.open_markets.count
    linked = Market.open_markets.where.not(pledge_id: nil).where.not(yes_price: nil).includes(:pledge).by_volume.first

    [
      ["Is Mayor Mamdani keeping his promises?",
       "As of #{as_of}, Monitor Mamdani rates #{counts["kept"].to_i} of #{pledges.size} campaign promises as kept and #{counts["partially_kept"].to_i} as partially kept. " \
       "The full count is #{breakdown}. Each rating links to the primary sources behind it."],
      ["What were Zohran Mamdani's main campaign promises?",
       "His 2025 campaign promises include #{pledges.first(8).map { |pl| t = pl.title; t.split.drop(1).any? { _1.match?(/\A[A-Z]/) } ? t : t.downcase_first }.to_sentence}. " \
       "Monitor Mamdani tracks #{pledges.size} of them, each on its own page."],
      ["When does Mayor Mamdani's term end?",
       "Zohran Mamdani took office as Mayor of New York City on January 1, 2026. His four-year term ends on December 31, 2029, #{ActiveSupport::NumberHelper.number_to_delimited(days_left)} days from #{as_of}."],
      ["What do prediction markets say about Mamdani?",
       "Monitor Mamdani follows #{open_markets} open markets about the mayor on Kalshi and Polymarket." +
       (linked ? " For example, traders price \"#{linked.display_title}\" at #{linked.yes_percent}% YES." : "") +
       " Market prices show what traders expect, not a forecast by Monitor Mamdani."],
      ["How often is the Mamdani tracker updated?",
       "Promise ratings are checked every day, prediction market prices every hour, Mayor's Office releases every 3 hours, " \
       "NYC 311 data every morning, and a weekly recap is published every Monday."],
      ["Who runs Monitor Mamdani?",
       "Monitor Mamdani is a nonpartisan tracker built and run by the Virlo Team. Virlo is a short-form video intelligence company. " \
       "The site is not affiliated with the Mayor's Office or any campaign."]
    ]
  end
end
