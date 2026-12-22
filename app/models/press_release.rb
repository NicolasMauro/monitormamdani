class PressRelease < ApplicationRecord
  validates :url, :title, :published_on, presence: true
  scope :recent, -> { order(published_on: :desc, id: :desc) }
  scope :between, ->(from, to) { where(published_on: from..to) }

  def pledges = Pledge.where(slug: pledge_slugs)
end
