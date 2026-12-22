class PledgesController < ApplicationController
  def index
    @pledges = Pledge.ordered.to_a
    @counts = Pledge.status_counts
    @categories = @pledges.group_by(&:category)
    meta title: "Mamdani Promise Tracker: Status of All #{@pledges.size} Campaign Promises",
         description: "Is Mayor Mamdani keeping his promises? Status of each pledge, from the rent freeze to free buses and child care, with dated evidence and sources. Updated daily.",
         json_ld: [JsonLd.item_list(@pledges), JsonLd.breadcrumbs([["Promises", "/promises"]])]
  end

  def show
    @pledge = Pledge.find_by!(slug: params[:slug])
    @updates = @pledge.updates.to_a
    @markets = @pledge.markets.order(closed: :asc).by_volume.limit(8)
    @press = @pledge.press_releases.limit(10)
    @related = Pledge.where(category: @pledge.category).where.not(id: @pledge.id).ordered.limit(4)
    meta title: "Mamdani #{@pledge.title}: #{@pledge.status_label} (#{(@pledge.last_checked_at || Time.current).strftime('%b %Y')})",
         description: "#{@pledge.status_summary.to_s.truncate(150, separator: ' ')}".presence || @pledge.pledge_text.truncate(155),
         type: "article",
         json_ld: [JsonLd.pledge_article(@pledge), JsonLd.breadcrumbs([["Promises", "/promises"], [@pledge.title, "/promises/#{@pledge.slug}"]])]
  end
end
