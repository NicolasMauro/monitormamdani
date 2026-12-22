class WeeklyPost < ApplicationRecord
  validates :slug, :title, :description, :body_markdown, :week_start, :week_end, :published_at, presence: true
  scope :published, -> { where(published_at: ..Time.current).order(week_start: :desc) }
  def to_param = slug

  def self.slug_for(week_start) = week_start.strftime("%G-w%V")
end
