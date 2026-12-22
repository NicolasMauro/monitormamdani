class Pledge < ApplicationRecord
  STATUSES = {
    "not_started"    => { label: "Not started",    note: "No public action yet." },
    "in_progress"    => { label: "In progress",    note: "The administration has taken concrete steps." },
    "partially_kept" => { label: "Partially kept", note: "Part of the promise is delivered." },
    "kept"           => { label: "Kept",           note: "The promise is delivered as stated." },
    "stalled"        => { label: "Stalled",        note: "Work started, then stopped or is blocked." },
    "broken"         => { label: "Broken",         note: "The administration dropped it or did the opposite." }
  }.freeze

  has_many :updates, -> { order(occurred_on: :desc, id: :desc) }, class_name: "PledgeUpdate", dependent: :destroy
  has_many :markets, dependent: :nullify

  validates :slug, :title, :category, :pledge_text, presence: true
  validates :status, inclusion: { in: STATUSES.keys }

  scope :ordered, -> { order(:position, :id) }

  HEADINGS = YAML.load_file(Rails.root.join("config/promise_headings.yml")).freeze

  def to_param = slug
  def heading = HEADINGS.dig(slug, "h1") || "Mamdani's promise: #{title}"
  def search_title = HEADINGS.dig(slug, "title") || "Mamdani #{title}"
  def status_label = STATUSES.fetch(status)[:label]

  # Press releases that mention this pledge, newest first.
  def press_releases
    PressRelease.where("EXISTS (SELECT 1 FROM json_each(press_releases.pledge_slugs) WHERE json_each.value = ?)", slug)
                .order(published_on: :desc)
  end

  def self.status_counts
    counts = group(:status).count
    STATUSES.keys.index_with { |s| counts.fetch(s, 0) }
  end
end
