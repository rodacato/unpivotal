require "domain_helper"

RSpec.describe Stories::Domain::Tasks do
  def refused(reason) = eq(Stories::Domain::Refusal.new(reason))

  def item(body, done: false) = Stories::Domain::Tasks::Item.new(body:, done:)

  describe ".lines" do
    it "makes one task per line, in order, without blank lines or the spaces around them" do
      expect(described_class.lines("  Medir la propina \r\n\n\tCobrar el total\n")).to eq([ item("Medir la propina"), item("Cobrar el total") ])
    end

    it "leaves out the marker of a list" do
      pasted = "- Uno\n* Dos\n• Tres\n1. Cuatro\n12) Cinco"

      expect(described_class.lines(pasted).map(&:body)).to eq(%w[Uno Dos Tres Cuatro Cinco])
    end

    it "keeps what only looks like a marker" do
      expect(described_class.lines("-sin espacio\n1.5 kilos de café\n[no] es una marca").map(&:body))
        .to eq([ "-sin espacio", "1.5 kilos de café", "[no] es una marca" ])
    end

    it "takes a checklist mark, and an x makes the task done" do
      pasted = "- [x] Copiar el pedido\n- [ ] Avisar si se agotó\n[X] Mostrar el total"

      expect(described_class.lines(pasted)).to eq([ item("Copiar el pedido", done: true), item("Avisar si se agotó"), item("Mostrar el total", done: true) ])
    end

    it "makes no task of a line with only its marks" do
      expect(described_class.lines("- \n- [ ]\n[x]\nUna")).to eq([ item("Una") ])
    end

    it "refuses a text with no task in it" do
      expect(described_class.lines(" \n - \n")).to refused(:task_missing)
    end

    it "takes up to 50 tasks at once" do
      expect(described_class.lines((1..50).map { |n| "Tarea #{n}" }.join("\n")).size).to eq(50)
      expect(described_class.lines((1..51).map { |n| "Tarea #{n}" }.join("\n"))).to refused(:too_many_tasks)
    end

    it "takes a task of up to 250 characters, without counting its marks" do
      expect(described_class.lines("- [x] #{"a" * 250}").first.body.length).to eq(250)
      expect(described_class.lines("Corta\n#{"a" * 251}")).to refused(:task_too_long)
    end
  end

  describe ".check" do
    it "tells a task that is done or opened again" do
      expect(described_class.check(item("Uno"), done: true)).to eq(described_class::Edit.new(item: item("Uno", done: true), event: "task_done"))
      expect(described_class.check(item("Uno", done: true), done: false).event).to eq("task_reopened")
    end

    it "has nothing to tell when the task already was so" do
      expect(described_class.check(item("Uno", done: true), done: true).event).to be_nil
    end
  end

  describe ".correct" do
    def correct(body, saved: item("Uno"), was: saved.body) = described_class.correct(saved, body:, was:)

    it "keeps the new text on one line, and whether it was done" do
      expect(correct(" Dos\n más ", saved: item("Uno", done: true))).to eq(described_class::Edit.new(item: item("Dos más", done: true), event: "task_corrected"))
    end

    it "has nothing to tell when the text is the same, even if the writer began from another" do
      expect(correct("Uno", was: "Cero").event).to be_nil
    end

    it "refuses to replace a text that the writer did not see" do
      expect(correct("Mía", was: "Cero")).to refused(:changed_elsewhere)
    end

    it "refuses an empty or too long task" do
      expect(correct("  ")).to refused(:task_missing)
      expect(correct("a" * 251)).to refused(:task_too_long)
    end
  end
end
