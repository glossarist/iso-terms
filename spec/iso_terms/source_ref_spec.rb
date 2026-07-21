# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe IsoTerms::SourceRef do
  describe "parsing a full citation" do
    it "splits ISO references" do
      ref = described_class.new("ISO 80000-12:2019")
      expect(ref.publisher).to eq("ISO")
      expect(ref.id).to eq("80000-12:2019")
      expect(ref.to_s).to eq("ISO 80000-12:2019")
    end

    it "splits ISO/IEC references" do
      ref = described_class.new("ISO/IEC 12207:2017")
      expect(ref.publisher).to eq("ISO/IEC")
      expect(ref.id).to eq("12207:2017")
    end

    it "splits ISO/TS references" do
      ref = described_class.new("ISO/TS 19130-2:2014")
      expect(ref.publisher).to eq("ISO/TS")
      expect(ref.id).to eq("19130-2:2014")
    end

    it "splits IEC references" do
      ref = described_class.new("IEC 62430:2019")
      expect(ref.publisher).to eq("IEC")
      expect(ref.id).to eq("62430:2019")
    end

    it "splits ISO/R legacy references" do
      ref = described_class.new("ISO/R 305:1963")
      expect(ref.publisher).to eq("ISO/R")
      expect(ref.id).to eq("305:1963")
    end

    it "splits ISO/PAS references" do
      ref = described_class.new("ISO/PAS 18940-1:2025")
      expect(ref.publisher).to eq("ISO/PAS")
      expect(ref.id).to eq("18940-1:2025")
    end
  end

  describe "building from a hash" do
    it "accepts a hash in the concept-model shape" do
      ref = described_class.new("source" => "ISO", "id" => "80000-12:2019")
      expect(ref.publisher).to eq("ISO")
      expect(ref.id).to eq("80000-12:2019")
      expect(ref.to_h).to eq("source" => "ISO", "id" => "80000-12:2019")
    end
  end

  describe "serialization" do
    it "produces the concept-model Citation::Ref shape" do
      ref = described_class.new("ISO 80000-12:2019")
      expect(ref.to_h).to eq("source" => "ISO", "id" => "80000-12:2019")
    end

    it "round-trips through the citation string" do
      ref = described_class.new("ISO/TS 19130-2:2014")
      expect(described_class.new(ref.to_s)).to eq(ref)
    end
  end

  describe "value semantics" do
    it "is frozen" do
      expect(described_class.new("ISO 1:2020")).to be_frozen
    end

    it "implements == and eql? by value" do
      a = described_class.new("ISO 1:2020")
      b = described_class.new("ISO 1:2020")
      expect(a).to eq(b)
      expect(a.eql?(b)).to be true
      expect(a.hash).to eq(b.hash)
    end
  end
end
