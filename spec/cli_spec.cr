require "spec"

describe "cli" do
  it "prints a plan for every Attio and Pipedrive plan" do
    out = `crystal run src/cli.cr -- --records 1000 --seats 2 --annual 2>&1`
    $?.success?.should be_true
    %w(Free Plus Pro Lite Growth Premium Ultimate).each { |n| out.should contain n }
  end

  it "fails with a message on bad input" do
    out = `crystal run src/cli.cr -- --records 100 --seats 0 2>&1`
    $?.success?.should be_false
    out.should contain "error:"
  end
end
