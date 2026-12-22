class PledgeUpdate < ApplicationRecord
  belongs_to :pledge, touch: true
  validates :occurred_on, :headline, :source_url, :source_name, presence: true
  validates :source_url, format: { with: %r{\Ahttps?://\S+\z} }

  scope :recent, -> { order(occurred_on: :desc, id: :desc) }
  def status_change? = status_to.present? && status_to != status_from
end
