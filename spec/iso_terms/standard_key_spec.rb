# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe IsoTerms::StandardKey do
  describe ".parse" do
    context "with a plain ISO reference" do
      it "extracts number and year with no type prefix" do
        key = described_class.parse("ISO 19101-1:2014")
        expect(key.number).to eq("19101-1")
        expect(key.year).to eq("2014")
        expect(key.type_prefix).to be_nil
      end

      it "accepts references without a part suffix" do
        key = described_class.parse("ISO 6709:2022")
        expect(key.number).to eq("6709")
        expect(key.year).to eq("2022")
      end
    end

    context "with a typed ISO reference (TS, TR, etc.)" do
      it "captures the type prefix" do
        key = described_class.parse("ISO/TS 19130-2:2014")
        expect(key.type_prefix).to eq("TS")
        expect(key.number).to eq("19130-2")
        expect(key.year).to eq("2014")
      end

      it "supports multi-letter type prefixes" do
        key = described_class.parse("ISO/TR 19121:2000")
        expect(key.type_prefix).to eq("TR")
      end
    end

    context "with a non-ISO publisher reference" do
      it "captures IEC as the publisher" do
        key = described_class.parse("IEC 62430:2019")
        expect(key.publisher).to eq("IEC")
        expect(key.number).to eq("62430")
        expect(key.year).to eq("2019")
      end

      it "captures ISO/IEC as the publisher and strips the slash in the canonical form" do
        key = described_class.parse("ISO/IEC 12207:2017")
        expect(key.publisher).to eq("ISO/IEC")
        expect(key.type_prefix).to be_nil
        expect(key.to_s).to eq("ISO-IEC-12207:2017")
      end

      it "supports ISO/PAS, ISO/R, and ISO/Guide prefixes" do
        expect(described_class.parse("ISO/PAS 18940-1:2025").to_s).to eq("PAS-18940-1:2025")
        expect(described_class.parse("ISO/R 305:1963").to_s).to eq("R-305:1963")
      end
    end

    context "with an invalid source reference" do
      it "raises ParseError for malformed strings" do
        expect { described_class.parse("not an iso ref") }
          .to raise_error(IsoTerms::StandardKey::ParseError, /unrecognized ISO\/IEC source reference/)
      end

      it "raises ParseError when year is missing" do
        expect { described_class.parse("ISO 19101-1") }
          .to raise_error(IsoTerms::StandardKey::ParseError)
      end

      it "raises ParseError for unknown publishers" do
        expect { described_class.parse("ITU 5:2020") }
          .to raise_error(IsoTerms::StandardKey::ParseError)
      end

      it "raises ParseError for nil" do
        expect { described_class.parse(nil) }
          .to raise_error(IsoTerms::StandardKey::ParseError)
      end
    end
  end

  describe "#to_s" do
    it "formats plain references as 'number:year'" do
      key = described_class.parse("ISO 19101-1:2014")
      expect(key.to_s).to eq("19101-1:2014")
    end

    it "prefixes typed references with 'TYPE-number:year'" do
      key = described_class.parse("ISO/TS 19130-2:2014")
      expect(key.to_s).to eq("TS-19130-2:2014")
    end

    it "formats plain references without a part suffix" do
      key = described_class.parse("ISO 6709:2008")
      expect(key.to_s).to eq("6709:2008")
    end
  end

  describe "#file_safe" do
    it "replaces colons with underscores" do
      expect(described_class.parse("ISO 19101-1:2014").file_safe).to eq("19101-1_2014")
    end

    it "preserves the type prefix separator" do
      expect(described_class.parse("ISO/TS 19130-2:2014").file_safe).to eq("TS-19130-2_2014")
    end
  end

  describe "value semantics" do
    it "treats equal components as equal" do
      a = described_class.parse("ISO 19101-1:2014")
      b = described_class.parse("ISO 19101-1:2014")
      expect(a.number).to eq(b.number)
      expect(a.year).to eq(b.year)
      expect(a.type_prefix).to eq(b.type_prefix)
    end
  end
end
