# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe IsoTerms::StandardKey do
  describe ".parse" do
    it "returns a StandardKey wrapping a Pubid identifier" do
      key = described_class.parse("ISO 19101-1:2014")
      expect(key).to be_a(described_class)
      expect(key.identifier).to respond_to(:to_s)
    end

    it "raises ParseError for nil" do
      expect { described_class.parse(nil) }
        .to raise_error(IsoTerms::StandardKey::ParseError)
    end

    it "raises ParseError for malformed strings" do
      expect { described_class.parse("not an iso ref") }
        .to raise_error(IsoTerms::StandardKey::ParseError)
    end

    # Pubid is lenient about missing year (defaults to undated form);
    # we don't second-guess that here.
  end

  describe "#to_s — bare ISO references" do
    it "keeps the ISO prefix" do
      expect(described_class.parse("ISO 19101-1:2014").to_s).to eq("ISO-19101-1:2014")
    end

    it "accepts references without a part suffix" do
      expect(described_class.parse("ISO 6709:2008").to_s).to eq("ISO-6709:2008")
    end

    it "supports multi-segment parts like 60601-1-11" do
      expect(described_class.parse("IEC 60601-1-11:2010").to_s)
        .to eq("IEC-60601-1-11:2010")
    end
  end

  describe "#to_s — typed ISO references" do
    it "keeps ISO + TS prefix" do
      expect(described_class.parse("ISO/TS 19130-2:2014").to_s).to eq("ISO-TS-19130-2:2014")
    end

    it "keeps ISO + TR prefix" do
      expect(described_class.parse("ISO/TR 19121:2000").to_s).to eq("ISO-TR-19121:2000")
    end

    it "keeps ISO + PAS prefix" do
      expect(described_class.parse("ISO/PAS 18940-1:2025").to_s).to eq("ISO-PAS-18940-1:2025")
    end

    it "keeps ISO + R (recommendation) prefix" do
      expect(described_class.parse("ISO/R 305:1963").to_s).to eq("ISO-R-305:1963")
    end
  end

  describe "#to_s — non-ISO publishers" do
    it "keeps IEC" do
      expect(described_class.parse("IEC 62430:2019").to_s).to eq("IEC-62430:2019")
    end

    it "keeps ISO/IEC as a joint publisher" do
      expect(described_class.parse("ISO/IEC 12207:2017").to_s).to eq("ISO-IEC-12207:2017")
    end

    it "keeps ISO/IEC/IEEE joint publishers" do
      expect(described_class.parse("ISO/IEC/IEEE 80005-2:2016").to_s)
        .to eq("ISO-IEC-IEEE-80005-2:2016")
    end

    it "keeps IEC/IEEE joint publishers" do
      expect(described_class.parse("IEC/IEEE 60076-57:2018").to_s)
        .to eq("IEC-IEEE-60076-57:2018")
    end
  end

  describe "#file_safe" do
    it "replaces colons with underscores" do
      expect(described_class.parse("ISO 19101-1:2014").file_safe).to eq("ISO-19101-1_2014")
    end

    it "preserves the type prefix separator" do
      expect(described_class.parse("ISO/TS 19130-2:2014").file_safe).to eq("ISO-TS-19130-2_2014")
    end
  end

  describe "value semantics" do
    it "treats equal canonical forms as equal" do
      a = described_class.parse("ISO 19101-1:2014")
      b = described_class.parse("ISO 19101-1:2014")
      expect(a).to eq(b)
      expect(a.hash).to eq(b.hash)
    end
  end
end
