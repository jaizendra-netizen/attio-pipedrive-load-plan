require "spec"
require "../src/plans"

def job(records = 10_000, seats = 2, annual = false, tokens : Int32? = nil)
  LoadPlan::Job.new(records, seats, annual, tokens)
end

def attio(name, j)
  LoadPlan.attio(LoadPlan::ATTIO.find! { |p| p.name == name }, j)
end

def pipedrive(name, j)
  LoadPlan.pipedrive(LoadPlan::PIPEDRIVE.find! { |p| p.name == name }, j)
end

describe LoadPlan do
  it "loads 10,000 Attio records in about 7 minutes (25 writes a second)" do
    r = attio("Plus", job)
    r.seconds.should eq 400
    LoadPlan.fmt_time(r.seconds).should eq "7 min"
  end

  it "uses one call a record on Attio, an upsert that also covers records that exist" do
    attio("Pro", job).calls.should eq 10_000
  end

  it "prices Attio per seat by billing period" do
    attio("Plus", job(annual: true)).monthly_cost.should eq 70
    attio("Plus", job).monthly_cost.should eq 88
    attio("Free", job(seats: 3)).monthly_cost.should eq 0
  end

  it "flags Attio seat and record limits" do
    attio("Free", job(seats: 5)).notes.any?(&.includes?("seats")).should be_true
    attio("Free", job(records: 60_000, seats: 1)).notes.any?(&.includes?("records")).should be_true
    attio("Pro", job(seats: 50)).notes.any?(&.includes?("seats this plan allows")).should be_false
  end

  it "needs two calls a record on Pipedrive (search first, then create)" do
    pipedrive("Lite", job).calls.should eq 20_000
  end

  it "prices Pipedrive per seat" do
    pipedrive("Lite", job(annual: true)).monthly_cost.should eq 28
    pipedrive("Ultimate", job(seats: 3)).monthly_cost.should eq 297
  end

  it "computes the daily token budget from the multiplier and seats" do
    r = pipedrive("Premium", job(seats: 4))
    r.notes.first.should contain "600000"
  end

  it "gives days only when tokens per call is supplied" do
    pipedrive("Lite", job).days.should be_nil
    pipedrive("Lite", job).notes.any?(&.includes?("not stated")).should be_true
    # 20,000 calls x 10 tokens = 200,000 against 60,000 a day (30,000 x 1 x 2 seats) = 4 days
    pipedrive("Lite", job(tokens: 10)).days.should eq 4
  end

  it "takes longer on Lite's burst limit than on Ultimate's" do
    pipedrive("Lite", job).seconds.should be > pipedrive("Ultimate", job).seconds
  end

  it "includes the search-rate floor: 10 searches per 2 seconds" do
    # 10,000 searches at 5 a second = 2,000 s, plus 10,000 writes at 10 a second on Lite = 1,000 s
    pipedrive("Lite", job).seconds.should eq 3_000
  end

  it "rejects bad input" do
    expect_raises(ArgumentError) { LoadPlan::Job.new(0, 1, false) }
    expect_raises(ArgumentError) { LoadPlan::Job.new(10, 0, false) }
    expect_raises(ArgumentError) { LoadPlan::Job.new(10, 1, false, 0) }
  end

  it "renders the source and prints not stated for unknown tokens" do
    j = job
    out = LoadPlan.render(LoadPlan.plan_all(j), j)
    out.should contain "onegtmlab.dev/tool-directory/compare/attio-vs-pipedrive"
    out.should contain "not stated"
  end
end
