# frozen_string_literal: true

require_relative "../spec_helper"
require "pubid"

RSpec.describe IsoTerms::ConceptId do
  let(:identifier) { Pubid::Iso.parse("ISO 19101-1:2014") }

  describe ".parse" do
    it "returns a ConceptId wrapping the parsed Pubid identifier" do
      id = described_class.parse("ISO 19101-1:2014", term_id: "3.1")
      expect(id).to be_a(described_class)
      expect(id.term_id).to eq("3.1")
      expect(id.identifier).to respond_to(:to_slug)
    end

    it "raises ParseError for nil" do
      expect { described_class.parse(nil, term_id: "3.1") }
        .to raise_error(IsoTerms::ConceptId::ParseError)
    end

    it "raises ParseError for malformed strings" do
      expect { described_class.parse("not an iso ref", term_id: "3.1") }
        .to raise_error(IsoTerms::ConceptId::ParseError)
    end

    it "normalises non-breaking spaces in the source reference" do
      ref_with_nbsp = "ISO 19101-1:2014"
      id = described_class.parse(ref_with_nbsp, term_id: "3.1")
      expect(id.to_s).to eq("iso.19101-1.2014:3.1")
    end
  end

  describe "#to_s" do
    it "joins the pubid slug and term id with a colon" do
      id = described_class.new(identifier:, term_id: "3.1")
      expect(id.to_s).to eq("iso.19101-1.2014:3.1")
    end

    it "supports multi-segment term ids (e.g. '3.1.1')" do
      id = described_class.new(identifier:, term_id: "3.1.1")
      expect(id.to_s).to eq("iso.19101-1.2014:3.1.1")
    end

    it "preserves the type prefix from the slug" do
      ts_id = Pubid::Iso.parse("ISO/TS 19130-2:2014")
      id = described_class.new(identifier: ts_id, term_id: "3.1")
      expect(id.to_s).to eq("iso.ts.19130-2.2014:3.1")
    end

    it "handles multi-segment part numbers" do
      iec_id = Pubid::Iso.parse("IEC 60601-1-11:2010")
      id = described_class.new(identifier: iec_id, term_id: "3.1")
      expect(id.to_s).to eq("iec.60601-1-11.2010:3.1")
    end

    it "handles joint publishers" do
      joint_id = Pubid::Iso.parse("ISO/IEC 12207:2017")
      id = described_class.new(identifier: joint_id, term_id: "3.1")
      expect(id.to_s).to eq("iso-iec.12207.2017:3.1")
    end
  end

  describe "#file_safe" do
    it "replaces the colon with an underscore" do
      id = described_class.new(identifier:, term_id: "3.1")
      expect(id.file_safe).to eq("iso.19101-1.2014_3.1")
    end

    it "handles multi-segment term ids" do
      id = described_class.new(identifier:, term_id: "3.1.1")
      expect(id.file_safe).to eq("iso.19101-1.2014_3.1.1")
    end
  end

  describe "readers" do
    it "exposes identifier and term_id" do
      id = described_class.new(identifier:, term_id: "3.1")
      expect(id.identifier).to eq(identifier)
      expect(id.term_id).to eq("3.1")
    end
  end

  describe "value semantics" do
    it "treats equal slug+term_id as equal" do
      a = described_class.parse("ISO 19101-1:2014", term_id: "3.1")
      b = described_class.parse("ISO 19101-1:2014", term_id: "3.1")
      expect(a).to eq(b)
      expect(a.hash).to eq(b.hash)
    end
  end
end
