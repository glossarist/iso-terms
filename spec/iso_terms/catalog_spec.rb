# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe IsoTerms::Catalog do
  let(:tmpdir) { Dir.mktmpdir("iso_terms-catalog-spec") }
  let(:catalog_dir) { File.join(tmpdir, "catalog") }

  before do
    FileUtils.mkdir_p(catalog_dir)
    FileUtils.cp(sample_catalog_path,
                 File.join(catalog_dir, IsoTerms::Catalog::METADATA_FILENAME))
  end

  after { FileUtils.rm_rf(tmpdir) }

  describe "default committee (TC 211)" do
    let(:catalog) { described_class.new(catalog_dir, selection: IsoTerms::Selection.new) }

    it "loads and filters TC 211 published base documents" do
      catalog.refresh
      refs = catalog.deliverables.map(&:reference)

      expect(refs).to include("ISO 19101-1:2014")
      expect(refs).to include("ISO 6709:2008")
      expect(refs).to include("ISO 19105:2000")

      # Excluded: amendment (supplementType = "Amd")
      expect(refs).not_to include("ISO 19131:2007/Amd 1:2011")

      # Excluded: wrong committee
      expect(refs).not_to include("ISO 9000:2015")

      # Excluded: null languages
      expect(refs).not_to include("ISO 19109:2015")
    end

    it "returns self for chaining" do
      result = catalog.refresh
      expect(result).to eq(catalog)
    end

    it "auto-loads from cached JSONL without calling refresh" do
      expect(catalog.deliverables).not_to be_empty
      catalog.deliverables.each do |d|
        expect(d).to be_a(Obp::Access::Deliverable)
        expect(d.owner_committee).to eq("ISO/TC 211")
      end
    end
  end

  describe "custom committee" do
    let(:catalog) { described_class.new(catalog_dir, selection: IsoTerms::Selection.new(committee: "ISO/TC 176/SC 1")) }

    it "filters by the specified committee" do
      catalog.refresh
      refs = catalog.deliverables.map(&:reference)
      expect(refs).to eq(["ISO 9000:2015"])
    end
  end

  describe "all committees (nil)" do
    let(:catalog) { described_class.new(catalog_dir, selection: IsoTerms::Selection.new(committee: nil)) }

    it "returns all published base deliverables regardless of committee" do
      catalog.refresh
      refs = catalog.deliverables.map(&:reference)
      expect(refs).to include("ISO 19101-1:2014")
      expect(refs).to include("ISO 9000:2015")
      expect(refs.size).to eq(4)
    end
  end

  describe "references mode" do
    let(:catalog) { described_class.new(catalog_dir, selection: IsoTerms::Selection.new(references: ["ISO 19101-1:2014"])) }

    it "selects deliverables matching the reference list" do
      catalog.refresh
      refs = catalog.deliverables.map(&:reference)
      expect(refs).to eq(["ISO 19101-1:2014"])
    end

    it "ignores committee when references are provided" do
      expect(catalog.selection.committee).to be_nil
    end

    it "normalizes references case-insensitively" do
      catalog = described_class.new(catalog_dir,
                                    selection: IsoTerms::Selection.new(references: ["iso 19101-1:2014"]))
      catalog.refresh
      refs = catalog.deliverables.map(&:reference)
      expect(refs).to include("ISO 19101-1:2014")
    end

    it "selects multiple references across committees" do
      catalog = described_class.new(catalog_dir,
                                    selection: IsoTerms::Selection.new(references: ["ISO 19101-1:2014", "ISO 9000:2015"]))
      catalog.refresh
      refs = catalog.deliverables.map(&:reference)
      expect(refs).to contain_exactly("ISO 19101-1:2014", "ISO 9000:2015")
    end
  end

  describe "#deliverables" do
    it "returns empty array when no cached metadata exists" do
      catalog = described_class.new(Dir.mktmpdir("empty"), selection: IsoTerms::Selection.new)
      expect(catalog.deliverables).to eq([])
    end
  end
end
