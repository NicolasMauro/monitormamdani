class SocialController < ApplicationController
  def index
    @snap = Snapshot.latest("social")
    meta title: "Mamdani on TikTok, Reels and Shorts: What People Watched This Week",
         description: "The most-watched short-form videos about Mayor Zohran Mamdani this week on TikTok, Instagram Reels and YouTube Shorts, with topics and creators. Data by Virlo."
  end
end
