namespace :pledges do
  desc "Build the promise list with Claude (one time, costs a few dollars)"
  task bootstrap: :environment do
    PledgeBootstrap.new.run.each { |p| puts "#{p.slug}: #{p.title}" }
    PressSync.retag!
  end

  desc "Check every pledge now (costs about $0.30 per pledge)"
  task check_all: :environment do
    Pledge.ordered.each { |p| puts PledgeChecker.new(p).run.inspect }
  end
end

namespace :sync do
  desc "Run every free data sync once"
  task all: :environment do
    puts "markets: #{MarketSync.run}"
    puts "press: #{PressSync.run}"
    SyncCityDataJob.perform_now
    puts "311: done"
    SyncSocialJob.perform_now
    puts "social: done"
  end

  desc "Load older press releases (months back from today)"
  task :press_history, [:months] => :environment do |_, args|
    n = (args[:months] || 12).to_i
    months = (0...n).map { |i| Date.current << i }
    loop do
      n = PressSync.run(months:)
      puts "press: #{n}"
      break if n.zero?
    end
  end
end

namespace :virlo do
  desc "Suggest keywords for the Mamdani agent (free)"
  task suggest: :environment do
    puts JSON.pretty_generate(Sources::Virlo.suggest_keywords)
  end
end

namespace :weekly do
  desc "Write the weekly post for the week that starts on WEEK_START (YYYY-MM-DD), default last week"
  task write: :environment do
    start = ENV["WEEK_START"] ? Date.iso8601(ENV["WEEK_START"]) : Date.current.beginning_of_week - 7
    post = WeeklyPostWriter.new(week_start: start).run(force: ENV["FORCE"] == "1")
    puts "#{post.slug}: #{post.title}"
  end
end
