class CityController < ApplicationController
  def three11
    @snap = Snapshot.latest("nyc311")
    @history = Snapshot.where(kind: "nyc311").order(taken_on: :desc).limit(12).to_a.reverse
    meta title: "NYC 311 Complaints This Week Under Mayor Mamdani",
         description: "Weekly NYC 311 service requests: total complaints, top complaint types, heat and hot water, and borough split, compared with last week and last year."
  end
end
