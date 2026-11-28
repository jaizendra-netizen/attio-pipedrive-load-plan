# Load planning for the OneGTMLab comparison "Attio vs Pipedrive"
# https://www.onegtmlab.dev/tool-directory/compare/attio-vs-pipedrive
# (page verified 25 Oct 2026, read 28 Nov 2026). Prices are US dollars a seat a month
# on Pipedrive's global US$ price book. A value of nil means the page does not state it.
module LoadPlan
  SOURCE = "https://www.onegtmlab.dev/tool-directory/compare/attio-vs-pipedrive"
  READ   = "page verified 25 Oct 2026, read 28 Nov 2026"

  ATTIO_WRITES_PER_SEC = 25
  ATTIO_READS_PER_SEC  = 100
  PIPEDRIVE_SEARCH_PER_2S = 10 # on every plan
  PIPEDRIVE_BASE_TOKENS   = 30_000

  record AttioPlan, name : String, monthly : Int32?, annual : Int32?, max_seats : Int32?, max_records : Int32, max_objects : Int32?
  record PipedrivePlan, name : String, monthly : Int32, annual : Int32, multiplier : Int32, burst_per_2s : Int32

  ATTIO = [
    AttioPlan.new("Free", 0, 0, 3, 50_000, 3),
    AttioPlan.new("Plus", 44, 35, 10, 250_000, 5),
    AttioPlan.new("Pro", 99, 79, nil, 1_000_000, 12),
  ]

  PIPEDRIVE = [
    PipedrivePlan.new("Lite", 24, 14, 1, 20),
    PipedrivePlan.new("Growth", 49, 39, 2, 40),
    PipedrivePlan.new("Premium", 79, 59, 5, 100),
    PipedrivePlan.new("Ultimate", 99, 79, 7, 120),
  ]

  struct Job
    getter records : Int32
    getter seats : Int32
    getter annual : Bool
    getter tokens_per_call : Int32?

    def initialize(@records, @seats, @annual, @tokens_per_call = nil)
      raise ArgumentError.new("records must be positive") unless @records > 0
      raise ArgumentError.new("seats must be positive") unless @seats > 0
      if t = @tokens_per_call
        raise ArgumentError.new("tokens per call must be positive") unless t > 0
      end
    end
  end

  record Result, tool : String, plan : String, monthly_cost : Int32?, calls : Int32, seconds : Int32,
    days : Int32?, notes : Array(String)

  def self.ceil_div(a : Int, b : Int) : Int32
    ((a + b - 1) // b).to_i32
  end

  def self.fmt_time(seconds : Int32) : String
    return "#{seconds} s" if seconds < 120
    m = ceil_div(seconds, 60)
    return "#{m} min" if m < 120
    "#{(m / 60.0).round(1)} h"
  end

  # Attio: companies are unique on domain and people on email, and a PUT upsert with matching_attribute
  # updates the existing record, so one call a record whether or not it exists. No batch endpoint.
  def self.attio(plan : AttioPlan, job : Job) : Result
    notes = [] of String
    price = job.annual ? plan.annual : plan.monthly
    cost = price ? price * job.seats : nil
    if (ms = plan.max_seats) && job.seats > ms
      notes << "needs more than the #{ms} seats this plan allows"
    end
    notes << "needs more than the #{plan.max_records} records this plan allows" if job.records > plan.max_records
    notes << "one upsert call a record (PUT with matching_attribute); no batch endpoint"
    seconds = ceil_div(job.records, ATTIO_WRITES_PER_SEC)
    Result.new("Attio", plan.name, cost, job.records, seconds, nil, notes)
  end

  # Pipedrive: no unique key on domain or email and no batch create, so each record is a search then a create
  # (a record that already exists needs the search plus an update, so still two calls).
  # The daily token budget is 30,000 x plan multiplier x seats; the page does not say what one call costs,
  # so days are only worked out when you pass --tokens-per-call.
  def self.pipedrive(plan : PipedrivePlan, job : Job) : Result
    notes = [] of String
    price = job.annual ? plan.annual : plan.monthly
    cost = price * job.seats
    search_calls = job.records
    write_calls = job.records
    calls = search_calls + write_calls
    search_seconds = ceil_div(search_calls * 2, PIPEDRIVE_SEARCH_PER_2S)
    write_seconds = ceil_div(write_calls * 2, plan.burst_per_2s)
    seconds = search_seconds + write_seconds
    budget = PIPEDRIVE_BASE_TOKENS.to_i64 * plan.multiplier * job.seats
    notes << "daily token budget #{budget} (30,000 x #{plan.multiplier} x #{job.seats} seats), shared by every user and integration"
    days = nil
    if t = job.tokens_per_call
      days = ceil_div(calls.to_i64 * t, budget)
      notes << "at #{t} tokens a call the #{calls} calls need #{days} day(s) of budget"
    else
      notes << "tokens a call: not stated on the page, pass --tokens-per-call to get days"
    end
    notes << "search first, then create: 2 calls a record (search allows #{PIPEDRIVE_SEARCH_PER_2S} per 2 seconds)"
    Result.new("Pipedrive", plan.name, cost, calls, seconds, days, notes)
  end

  def self.plan_all(job : Job) : Array(Result)
    ATTIO.map { |p| attio(p, job) } + PIPEDRIVE.map { |p| pipedrive(p, job) }
  end

  def self.render(results : Array(Result), job : Job) : String
    String.build do |io|
      io << "Source: " << SOURCE << " (" << READ << ")\n\n"
      io << "Loading " << job.records << " records, " << job.seats << " seat(s), billed " << (job.annual ? "annually" : "monthly") << "\n\n"
      results.each do |r|
        cost = r.monthly_cost ? "$#{r.monthly_cost} a month" : "not stated"
        io << sprintf("%-10s %-9s %-16s %9d calls  %-9s", r.tool, r.plan, cost, r.calls, fmt_time(r.seconds))
        io << "  " << r.days << " day(s)" if r.days
        io << "\n"
        r.notes.each { |n| io << "    - " << n << "\n" }
      end
    end
  end
end
