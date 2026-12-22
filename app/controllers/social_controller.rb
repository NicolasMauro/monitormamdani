class SocialController < ApplicationController
  def index
    @snap = Snapshot.latest("social")
    meta title: "Mamdani Videos on TikTok, Reels and Shorts This Week",
         description: "The most-watched short-form videos about Mayor Zohran Mamdani this week on TikTok, Instagram Reels and YouTube Shorts, with topics and creators. Data by Virlo."
  end
end
