require "rails_helper"
require "tmpdir"

RSpec.describe Importing::Adapters::TemporaryFiles do
  around { |example| Dir.mktmpdir { |folder| (@folder = "#{folder}/imports") && example.run } }

  let(:files) { described_class.new(folder: @folder) }

  it "keeps a text until it is deleted, and only the app can read it" do
    id = files.keep("ñ")
    expect(files.find(id).force_encoding("UTF-8")).to eq("ñ")
    expect(File.stat("#{@folder}/#{id}.json").mode & 0o777).to eq(0o600)

    files.delete(id)
    expect(files.find(id)).to be_nil
  end

  it "forgets the old ones when a new one arrives, or when one is asked for" do
    asking = { arrives: -> { files.keep("new") }, asked: ->(old) { expect(files.find(old)).to be_nil } }
    asking.each_value do |use|
      old, recent = files.keep("old"), files.keep("recent")
      FileUtils.touch("#{@folder}/#{old}.json", mtime: 61.minutes.ago.to_time)
      use.arity.zero? ? use.call : use.call(old)

      expect(File.exist?("#{@folder}/#{old}.json")).to be(false)
      expect(files.find(recent)).to eq("recent")
    end
  end

  it "never leaves its folder" do
    File.write("#{@folder}.json", "outside")
    files.keep("inside")

    [ "../imports", "../imports\n#{"a" * 32}", "", nil ].each { |id| expect(files.find(id)).to be_nil }
    files.delete("../imports")
    expect(File.exist?("#{@folder}.json")).to be(true)
  end
end
