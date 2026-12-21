# Tags text (press releases, market titles) with the pledges it is about, by keyword.
module PledgeMatcher
  module_function

  def slugs_for(text, pledges = Pledge.all.to_a)
    t = text.to_s.downcase
    pledges.select { |p| Array(p.keywords).any? { |k| k.present? && t.match?(/\b#{Regexp.escape(k.downcase)}\b/) } }.map(&:slug)
  end

  def pledge_for(text, pledges = Pledge.all.to_a)
    slug = slugs_for(text, pledges).first
    slug && pledges.find { |p| p.slug == slug }
  end
end
