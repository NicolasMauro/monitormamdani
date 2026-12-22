class CreateCoreTables < ActiveRecord::Migration[8.1]
  def change
    # A campaign promise and where it stands now.
    create_table :pledges do |t|
      t.string  :slug, null: false, index: { unique: true }
      t.string  :title, null: false
      t.string  :category, null: false
      t.text    :pledge_text, null: false        # what was promised, in plain words
      t.string  :pledge_source_url               # where the promise was made
      t.string  :status, null: false, default: "not_started"
      t.text    :status_summary                  # 2-4 sentences, why the status is what it is
      t.date    :status_changed_on
      t.datetime :last_checked_at
      t.json    :keywords, null: false, default: []  # for matching press releases and markets
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    # One dated piece of evidence for a pledge, always with a source.
    create_table :pledge_updates do |t|
      t.references :pledge, null: false, foreign_key: true
      t.date   :occurred_on, null: false
      t.string :headline, null: false
      t.text   :body
      t.string :source_url, null: false
      t.string :source_name, null: false
      t.string :status_from
      t.string :status_to
      t.timestamps
    end
    add_index :pledge_updates, [:pledge_id, :source_url]
    add_index :pledge_updates, :occurred_on

    # Mayor's Office press releases and transcripts from nyc.gov.
    create_table :press_releases do |t|
      t.string :url, null: false, index: { unique: true }
      t.string :title, null: false
      t.date   :published_on, null: false, index: true
      t.string :kind, null: false, default: "release"   # release | transcript | executive_order
      t.text   :body_text
      t.json   :pledge_slugs, null: false, default: []
      t.timestamps
    end

    # Prediction markets about the mayor (Polymarket + Kalshi).
    create_table :markets do |t|
      t.string   :source, null: false                 # polymarket | kalshi
      t.string   :external_id, null: false
      t.string   :title, null: false
      t.string   :url, null: false
      t.datetime :closes_at
      t.boolean  :closed, null: false, default: false
      t.string   :outcome                             # yes | no | nil while open
      t.decimal  :yes_price, precision: 6, scale: 4   # 0..1, last seen
      t.decimal  :volume, precision: 16, scale: 2
      t.datetime :last_seen_at
      t.references :pledge, foreign_key: true
      t.timestamps
    end
    add_index :markets, [:source, :external_id], unique: true

    create_table :market_prices do |t|
      t.references :market, null: false, foreign_key: true
      t.datetime :observed_at, null: false
      t.decimal  :yes_price, precision: 6, scale: 4, null: false
      t.decimal  :volume, precision: 16, scale: 2
    end
    add_index :market_prices, [:market_id, :observed_at]

    # One row per data feed per day: 311, budget, social, and so on.
    create_table :snapshots do |t|
      t.string :kind, null: false
      t.date   :taken_on, null: false
      t.json   :data, null: false, default: {}
      t.timestamps
    end
    add_index :snapshots, [:kind, :taken_on], unique: true

    create_table :weekly_posts do |t|
      t.string   :slug, null: false, index: { unique: true }   # 2026-w52
      t.date     :week_start, null: false
      t.date     :week_end, null: false
      t.string   :title, null: false
      t.string   :description, null: false
      t.text     :body_markdown, null: false
      t.json     :data, null: false, default: {}               # the numbers the post was written from
      t.json     :sources, null: false, default: []
      t.datetime :published_at, null: false
      t.timestamps
    end

    create_table :signups do |t|
      t.string :email, null: false, index: { unique: true }
      t.string :source_path
      t.timestamps
    end

    # Every paid API call, so cost is visible.
    create_table :api_calls do |t|
      t.string  :provider, null: false     # anthropic | virlo
      t.string  :purpose, null: false
      t.integer :input_tokens
      t.integer :output_tokens
      t.integer :web_searches
      t.decimal :cost_usd, precision: 10, scale: 4
      t.timestamps
    end
  end
end
