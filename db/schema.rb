# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_21_000001) do
  create_table "api_calls", force: :cascade do |t|
    t.string "provider", null: false
    t.string "purpose", null: false
    t.integer "input_tokens"
    t.integer "output_tokens"
    t.integer "web_searches"
    t.decimal "cost_usd", precision: 10, scale: 4
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "market_prices", force: :cascade do |t|
    t.integer "market_id", null: false
    t.datetime "observed_at", null: false
    t.decimal "yes_price", precision: 6, scale: 4, null: false
    t.decimal "volume", precision: 16, scale: 2
    t.index ["market_id", "observed_at"], name: "index_market_prices_on_market_id_and_observed_at"
    t.index ["market_id"], name: "index_market_prices_on_market_id"
  end

  create_table "markets", force: :cascade do |t|
    t.string "source", null: false
    t.string "external_id", null: false
    t.string "title", null: false
    t.string "url", null: false
    t.datetime "closes_at"
    t.boolean "closed", default: false, null: false
    t.string "outcome"
    t.decimal "yes_price", precision: 6, scale: 4
    t.decimal "volume", precision: 16, scale: 2
    t.datetime "last_seen_at"
    t.integer "pledge_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pledge_id"], name: "index_markets_on_pledge_id"
    t.index ["source", "external_id"], name: "index_markets_on_source_and_external_id", unique: true
  end

  create_table "pledge_updates", force: :cascade do |t|
    t.integer "pledge_id", null: false
    t.date "occurred_on", null: false
    t.string "headline", null: false
    t.text "body"
    t.string "source_url", null: false
    t.string "source_name", null: false
    t.string "status_from"
    t.string "status_to"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["occurred_on"], name: "index_pledge_updates_on_occurred_on"
    t.index ["pledge_id", "source_url"], name: "index_pledge_updates_on_pledge_id_and_source_url"
    t.index ["pledge_id"], name: "index_pledge_updates_on_pledge_id"
  end

  create_table "pledges", force: :cascade do |t|
    t.string "slug", null: false
    t.string "title", null: false
    t.string "category", null: false
    t.text "pledge_text", null: false
    t.string "pledge_source_url"
    t.string "status", default: "not_started", null: false
    t.text "status_summary"
    t.date "status_changed_on"
    t.datetime "last_checked_at"
    t.json "keywords", default: [], null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_pledges_on_slug", unique: true
  end

  create_table "press_releases", force: :cascade do |t|
    t.string "url", null: false
    t.string "title", null: false
    t.date "published_on", null: false
    t.string "kind", default: "release", null: false
    t.text "body_text"
    t.json "pledge_slugs", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["published_on"], name: "index_press_releases_on_published_on"
    t.index ["url"], name: "index_press_releases_on_url", unique: true
  end

  create_table "signups", force: :cascade do |t|
    t.string "email", null: false
    t.string "source_path"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_signups_on_email", unique: true
  end

  create_table "snapshots", force: :cascade do |t|
    t.string "kind", null: false
    t.date "taken_on", null: false
    t.json "data", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kind", "taken_on"], name: "index_snapshots_on_kind_and_taken_on", unique: true
  end

  create_table "weekly_posts", force: :cascade do |t|
    t.string "slug", null: false
    t.date "week_start", null: false
    t.date "week_end", null: false
    t.string "title", null: false
    t.string "description", null: false
    t.text "body_markdown", null: false
    t.json "data", default: {}, null: false
    t.json "sources", default: [], null: false
    t.datetime "published_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_weekly_posts_on_slug", unique: true
  end

  add_foreign_key "market_prices", "markets"
  add_foreign_key "markets", "pledges"
  add_foreign_key "pledge_updates", "pledges"
end
