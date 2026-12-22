class WeeklyPostsController < ApplicationController
  def index
    @posts = WeeklyPost.published
    meta title: "Mamdani News: Weekly Recap of the Mayor's Promises",
         description: "A dated weekly recap of Mayor Mamdani's promises, City Hall actions, prediction markets, 311 data and short-form video, written from the tracker's data."
  end

  def show
    @post = WeeklyPost.published.find_by!(slug: params[:slug])
    @newer = WeeklyPost.published.where("week_start > ?", @post.week_start).last
    @older = WeeklyPost.published.where("week_start < ?", @post.week_start).first
    meta title: @post.title, description: @post.description, type: "article",
         json_ld: [JsonLd.weekly_article(@post), JsonLd.breadcrumbs([["Weekly", "/weekly"], [@post.title, "/weekly/#{@post.slug}"]])]
  end
end
