class PressController < ApplicationController
  def index
    @releases = PressRelease.recent.limit(100)
    @by_month = PressRelease.group("strftime('%Y-%m', published_on)").count.sort.last(12)
    meta title: "Mayor Mamdani Press Releases and Executive Orders, Tracked",
         description: "Every Mayor's Office press release, transcript and executive order, linked to the campaign promise it touches. Updated every 3 hours from nyc.gov."
  end
end
