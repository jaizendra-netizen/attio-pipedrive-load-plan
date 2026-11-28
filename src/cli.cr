require "option_parser"
require "./plans"

records = 0
seats = 1
annual = false
tokens : Int32? = nil

parser = OptionParser.new do |p|
  p.banner = "usage: attio-pipedrive-load-plan --records N [options]"
  p.on("--records N", "records to write") { |v| records = v.to_i }
  p.on("--seats N", "seats you pay for") { |v| seats = v.to_i }
  p.on("--annual", "price annual billing") { annual = true }
  p.on("--tokens-per-call N", "Pipedrive tokens one call costs (the page does not state it)") { |v| tokens = v.to_i }
  p.on("-h", "--help") { puts p; exit }
end

begin
  parser.parse
  abort parser.to_s if records == 0
  job = LoadPlan::Job.new(records, seats, annual, tokens)
  puts LoadPlan.render(LoadPlan.plan_all(job), job)
rescue ex : ArgumentError | OptionParser::InvalidOption | OptionParser::MissingOption
  STDERR.puts "error: #{ex.message}"
  exit 2
end
