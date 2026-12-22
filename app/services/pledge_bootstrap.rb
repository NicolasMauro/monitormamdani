# One-time: build the list of campaign promises from primary sources (the 2025 campaign platform
# and the mayor's own statements), with a source URL for each. Run once with
#   bin/rails pledges:bootstrap
# then PledgeChecker sets each status. Existing pledges are left alone (matched by slug).
class PledgeBootstrap
  SYSTEM = <<~PROMPT.freeze
    You build the promise list for Monitor Mamdani, a nonpartisan tracker of the campaign promises
    of New York City Mayor Zohran Mamdani (elected November 2025, in office since January 1, 2026).
    Use his 2025 campaign platform (zohranfornyc.com/platform and archived copies), his own speeches
    and interviews, and established news reporting on his promises. Record each promise as he made it,
    in neutral words. Do not judge it.
  PROMPT

  CATEGORIES = %w[Housing Transit Childcare Affordability Safety Workers Taxes Health Climate Education Immigration Government].freeze

  SCHEMA = {
    type: "object", additionalProperties: false, required: %w[pledges],
    properties: {
      pledges: {
        type: "array",
        items: {
          type: "object", additionalProperties: false,
          required: %w[slug title category pledge_text pledge_source_url keywords],
          properties: {
            slug: { type: "string", description: "kebab-case, 2 to 4 words, for example rent-freeze" },
            title: { type: "string", description: "Short name, for example Rent freeze for stabilized units" },
            category: { type: "string", enum: CATEGORIES },
            pledge_text: { type: "string", description: "One or two sentences: exactly what he promised, with numbers and deadlines he gave" },
            pledge_source_url: { type: "string", description: "One of the URLs that were read" },
            keywords: { type: "array", items: { type: "string" }, description: "4 to 8 lowercase phrases that a press release or market title about this promise would contain" }
          }
        }
      }
    }
  }.freeze

  def run
    research = Claude.research(purpose: "bootstrap", system: SYSTEM, max_searches: 10, effort: "high", prompt: <<~P)
      List every concrete, checkable promise Zohran Mamdani made in his 2025 campaign for mayor:
      the major ones (rent freeze, fare-free buses, universal child care, city-owned grocery stores,
      Department of Community Safety, minimum wage, taxes on high earners and corporations, affordable
      housing construction) and the smaller specific ones. Skip slogans that cannot be checked.
      For each, give the exact promise, any number or deadline, and the URL of the source.
    P
    read = research[:sources].map { _1[:url] }
    data = Claude.structured(purpose: "bootstrap-list", system: SYSTEM, schema: SCHEMA, effort: "medium", prompt: <<~P)
      Research brief:
      #{research[:text]}

      URLs that were read (pledge_source_url must be one of these):
      #{read.map { "- #{_1}" }.join("\n")}

      Return 15 to 25 promises, the most important first.
    P

    data["pledges"].each_with_index.map do |p, i|
      Pledge.find_or_create_by!(slug: p["slug"].parameterize) do |row|
        row.title = p["title"].squish
        row.category = p["category"]
        row.pledge_text = p["pledge_text"].squish
        row.pledge_source_url = read.include?(p["pledge_source_url"]) ? p["pledge_source_url"] : nil
        row.keywords = Array(p["keywords"]).map { _1.downcase.squish }.uniq
        row.position = i
      end
    end
  end
end
