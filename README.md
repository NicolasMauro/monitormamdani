# Monitor Mamdani

The code behind [monitormamdani.com](https://monitormamdani.com), a tracker of the promises New York City Mayor Zohran Mamdani made in his 2025 campaign.

Each promise has a status and a dated list of evidence with links to the sources. The site also shows prediction market odds, City Hall press releases, 311 data, short-form video trends and a weekly recap. [Virlo](https://virlo.ai) builds and runs it.

You can use this code to track another mayor, governor or government.

## How it works

It is a Rails 8.1 app with SQLite. Solid Queue runs inside Puma, so one small machine serves the pages and runs the jobs.

| Job | Schedule (New York time) | Source | Needs |
|---|---|---|---|
| `SyncMarketsJob` | hourly | Kalshi, Polymarket | nothing |
| `SyncPressJob` | every 3 hours | nyc.gov press releases | nothing |
| `SyncCityDataJob` | daily, 6:30 AM | NYC 311 | nothing |
| `SyncSocialJob` | daily, 7 AM | Virlo API | Virlo key and agent |
| `CheckPledgesJob` | daily, 8 AM | Claude with web search | Anthropic key |
| `WeeklyPostJob` | Monday, 9 AM | Claude, from the data above | Anthropic key |

The schedule is in `config/recurring.yml` and runs in production only.

### How a promise gets its status

Claude checks the promises and publishes the result. No person approves each change first. The code sets these limits (`app/services/pledge_checker.rb`):

- New evidence must cite a URL that the research step read.
- A status change needs at least one cited piece of evidence.
- Every change stays on the site as a dated update, with the old and new status.

The [methodology page](https://monitormamdani.com/methodology) explains the status scale.

## Run it locally

You need Ruby 3.4 and Bundler.

```sh
git clone https://github.com/NicolasMauro/monitormamdani.git
cd monitormamdani
bin/setup --skip-server
bin/rails sync:all     # markets, press and 311; no key needed
bin/rails server
```

Open http://localhost:3000. On Windows, use `bundle install` and `ruby bin/rails db:prepare` instead of `bin/setup`, and put `ruby` before each other `bin/` command.

The promise list starts empty. The next two commands call Claude and cost money:

```sh
export ANTHROPIC_API_KEY=...
bin/rails pledges:bootstrap    # builds the promise list, a few dollars at most
bin/rails pledges:check_all    # checks every promise, about $0.30 to $0.45 each
```

`.env.example` lists every setting. The other tasks are in `lib/tasks/monitor.rake`.

## Make your own tracker

Change these parts:

- `app/services/pledge_bootstrap.rb` and `pledge_checker.rb`: the person, the promises and the trusted sources
- `app/services/sources/`: the data sources
- `app/services/weekly_post_writer.rb`: the weekly post
- `config/initializers/site.rb` and `app/views/`: the name and the text
- `app/services/index_now.rb`: the host check and key, with the matching key file in `public/`
- `fly.toml`: the app name, `SITE_URL` and `UMAMI_WEBSITE_ID`

Delete `config/credentials.yml.enc`. You cannot decrypt it, and the app does not use it. Use your own name and logo.

## Deploy

The live site runs on [Fly.io](https://fly.io) with one machine and one volume at `/rails/storage`. Set `SECRET_KEY_BASE`, `ADMIN_PASSWORD` and your API keys with `fly secrets set`, then run `fly deploy`. Any host that runs a Docker container with a persistent disk can work.

## Contribute

- **Wrong fact or status:** open an issue with the promise and a link to a source.
- **Code:** open a pull request. Run `bin/rubocop` and `bin/brakeman` first. There is no test suite yet, so say how you checked the change.

`legacy/` holds the first version of the site, a static page with serverless functions. It is there for reference only.

## License

The code is under the [MIT License](LICENSE).

The license does not cover material that belongs to other people: the campaign logo (`public/logo.jpg`, also in `public/og.png`), the images in `legacy/assets/`, and data from Kalshi, Polymarket, the City of New York, Virlo and news outlets.

This site is not affiliated with Zohran Mamdani, any campaign or the City of New York.
