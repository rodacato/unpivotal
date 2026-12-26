# Rails escapes a value, but without quotes a space in it still starts another attribute.
RSpec.describe "The attributes of the views" do
  it "have quotes around every value that is written by the code" do
    views = Dir[File.expand_path("../../app/views/**/*.erb", __dir__)]
    unquoted = views.flat_map { |view| File.readlines(view).grep(/[\w-]=<%=/).map { |line| "#{File.basename(view)}: #{line.strip}" } }

    expect(views).not_to be_empty
    expect(unquoted).to be_empty
  end
end
