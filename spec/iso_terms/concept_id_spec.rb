# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe IsoTerms::ConceptId do
  let(:standard_key) { IsoTerms::StandardKey.parse("ISO 19101-1:2014") }

  describe "#to_s" do
    it "joins standard key and term id with a colon" do
      id = described_class.new(standard_key: standard_key, term_id: "3.1")
      expect(id.to_s).to eq("ISO-19101-1:2014:3.1")
    end

    it "supports multi-segment term ids (e.g. '3.1.1')" do
      id = described_class.new(standard_key: standard_key, term_id: "3.1.1")
      expect(id.to_s).to eq("ISO-19101-1:2014:3.1.1")
    end

    it "preserves the type prefix from the standard key" do
      ts_key = IsoTerms::StandardKey.parse("ISO/TS 19130-2:2014")
      id = described_class.new(standard_key: ts_key, term_id: "3.1")
      expect(id.to_s).to eq("ISO-TS-19130-2:2014:3.1")
    end
  end

  describe "#file_safe" do
    it "replaces all colons with underscores" do
      id = described_class.new(standard_key: standard_key, term_id: "3.1")
      expect(id.file_safe).to eq("ISO-19101-1_2014_3.1")
    end

    it "handles multi-segment term ids" do
      id = described_class.new(standard_key: standard_key, term_id: "3.1.1")
      expect(id.file_safe).to eq("ISO-19101-1_2014_3.1.1")
    end
  end

  describe "readers" do
    it "exposes standard_key and term_id" do
      id = described_class.new(standard_key: standard_key, term_id: "3.1")
      expect(id.standard_key).to eq(standard_key)
      expect(id.term_id).to eq("3.1")
    end
  end
end
