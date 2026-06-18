# frozen_string_literal: true

require_relative "../spec_helper"
require "obp/access"

RSpec.describe IsoTerms::Selection do
  def make_deliverable(id:, reference:, committee: "ISO/TC 211")
    Obp::Access::Deliverable.new(
      "id" => id, "deliverableType" => "IS", "supplementType" => nil,
      "reference" => reference, "title" => { "en" => "x" },
      "publicationDate" => "2020", "edition" => 1, "icsCode" => [],
      "ownerCommittee" => committee, "currentStage" => 6060,
      "replaces" => nil, "replacedBy" => nil, "languages" => %w[en], "pages" => {}, "scope" => {}
    )
  end

  describe "default mode (no args)" do
    subject(:selection) { described_class.new }

    it "defaults to DEFAULT_COMMITTEE" do
      expect(selection.committee).to eq("ISO/TC 211")
    end

    it "reports :by_committee mode" do
      expect(selection.mode).to eq(:by_committee)
    end

    it "filters deliverables by committee" do
      deliverables = [
        make_deliverable(id: 1, reference: "ISO 19101-1:2014", committee: "ISO/TC 211"),
        make_deliverable(id: 2, reference: "ISO 9000:2015", committee: "ISO/TC 176")
      ]
      selected = selection.apply_to(deliverables)
      expect(selected.map(&:reference)).to eq(["ISO 19101-1:2014"])
    end

    it "describes the mode" do
      expect(selection.describe_mode).to eq("from ISO/TC 211")
    end
  end

  describe "explicit committee mode" do
    subject(:selection) { described_class.new(committee: "ISO/TC 204") }

    it "honors the explicit committee" do
      expect(selection.committee).to eq("ISO/TC 204")
      expect(selection.mode).to eq(:by_committee)
      expect(selection.describe_mode).to eq("from ISO/TC 204")
    end
  end

  describe "all-committees mode (nil)" do
    subject(:selection) { described_class.new(committee: nil) }

    it "returns all deliverables unfiltered" do
      deliverables = [
        make_deliverable(id: 1, reference: "ISO 19101-1:2014", committee: "ISO/TC 211"),
        make_deliverable(id: 2, reference: "ISO 9000:2015", committee: "ISO/TC 176")
      ]
      selected = selection.apply_to(deliverables)
      expect(selected.size).to eq(2)
    end

    it "reports :all mode" do
      expect(selection.mode).to eq(:all)
      expect(selection.describe_mode).to eq("from all committees")
    end
  end

  describe "references mode" do
    subject(:selection) { described_class.new(references: ["ISO 19101-1:2014", "iso 6709:2008"]) }

    it "ignores committee when references are given" do
      expect(selection.committee).to be_nil
    end

    it "reports :by_references mode" do
      expect(selection.mode).to eq(:by_references)
    end

    it "normalizes reference case-insensitively" do
      deliverables = [
        make_deliverable(id: 1, reference: "ISO 19101-1:2014"),
        make_deliverable(id: 2, reference: "ISO 6709:2008"),
        make_deliverable(id: 3, reference: "ISO 9000:2015")
      ]
      selected = selection.apply_to(deliverables)
      expect(selected.map(&:reference)).to contain_exactly("ISO 19101-1:2014", "ISO 6709:2008")
    end

    it "selects across committees" do
      deliverables = [
        make_deliverable(id: 1, reference: "ISO 19101-1:2014", committee: "ISO/TC 211"),
        make_deliverable(id: 2, reference: "ISO 9000:2015", committee: "ISO/TC 176")
      ]
      selection = described_class.new(references: ["ISO 19101-1:2014", "ISO 9000:2015"])
      selected = selection.apply_to(deliverables)
      expect(selected.size).to eq(2)
    end

    it "describes the mode with reference count" do
      expect(selection.describe_mode).to eq("matching 2 reference(s)")
    end
  end

  describe "precedence rule" do
    it "references win over committee even when both are provided" do
      selection = described_class.new(references: ["ISO 9000:2015"], committee: "ISO/TC 211")
      expect(selection.committee).to be_nil
      expect(selection.references).to eq(["ISO 9000:2015"])
    end
  end
end
