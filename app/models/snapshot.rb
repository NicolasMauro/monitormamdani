class Snapshot < ApplicationRecord
  KINDS = %w[nyc311 budget mmr social legislation].freeze
  validates :kind, inclusion: { in: KINDS }

  def self.latest(kind) = where(kind: kind).order(taken_on: :desc).first
  def self.record!(kind, data, on: Date.current)
    row = find_or_initialize_by(kind: kind, taken_on: on)
    row.update!(data: data)
    row
  end
end
