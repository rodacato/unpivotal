require "i18n/tasks"

RSpec.describe "config/locales/es.yml" do
  let(:i18n) { I18n::Tasks::BaseTask.new }

  it "has every key that the code reads" do
    missing = i18n.missing_keys

    expect(missing).to be_empty, "Missing from es.yml: #{missing.key_names.join(", ")}"
  end

  it "has no key that the code no longer reads" do
    unused = i18n.unused_keys

    expect(unused).to be_empty, "Unused in es.yml (or add it to ignore_unused in config/i18n-tasks.yml): #{unused.key_names.join(", ")}"
  end

  it "gives a text the same variables wherever it is translated" do
    expect(i18n.inconsistent_interpolations).to be_empty
  end
end
