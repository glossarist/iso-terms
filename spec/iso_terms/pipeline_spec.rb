# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe IsoTerms::Pipeline do
  let(:tmpdir) { Dir.mktmpdir("iso_terms-pipeline-spec") }
  let(:pipeline) { described_class.new(root_dir: tmpdir) }

  after { FileUtils.rm_rf(tmpdir) }

  describe "#initialize" do
    it "sets catalog, cache, and dataset directories under root" do
      expect(pipeline.catalog_dir).to eq(File.join(tmpdir, "catalog"))
      expect(pipeline.cache_dir).to eq(File.join(tmpdir, "cache"))
      expect(pipeline.dataset_dir).to eq(File.join(tmpdir, "dataset"))
    end

    it "defaults to TC 211 and en, fr" do
      expect(pipeline.committee).to eq("ISO/TC 211")
      expect(pipeline.languages).to eq(%w[en fr])
      expect(pipeline.references).to be_nil
    end

    it "accepts a custom committee" do
      p = described_class.new(root_dir: tmpdir, committee: "ISO/TC 204")
      expect(p.committee).to eq("ISO/TC 204")
    end

    it "accepts custom languages" do
      p = described_class.new(root_dir: tmpdir, languages: %w[en ru])
      expect(p.languages).to eq(%w[en ru])
    end

    it "sets committee to nil when references are provided" do
      p = described_class.new(root_dir: tmpdir,
                              committee: "ISO/TC 204",
                              references: ["ISO 19115-1:2014"])
      expect(p.committee).to be_nil
      expect(p.references).to eq(["ISO 19115-1:2014"])
    end
  end

  describe "#refresh" do
    it "delegates to Catalog" do
      mock_catalog = instance_double(IsoTerms::Catalog)
      allow(IsoTerms::Catalog).to receive(:new).and_return(mock_catalog)
      allow(mock_catalog).to receive(:refresh).and_return(mock_catalog)
      allow(mock_catalog).to receive(:deliverables).and_return([])

      pipeline.refresh
      expect(mock_catalog).to have_received(:refresh).with(force: false)
    end
  end

  describe "#fetch" do
    it "delegates to Fetcher with catalog deliverables" do
      mock_catalog = instance_double(IsoTerms::Catalog)
      mock_fetcher = instance_double(IsoTerms::Fetcher)
      allow(IsoTerms::Catalog).to receive(:new).and_return(mock_catalog)
      allow(IsoTerms::Fetcher).to receive(:new).and_return(mock_fetcher)
      allow(mock_catalog).to receive(:refresh).and_return(mock_catalog)
      allow(mock_catalog).to receive(:deliverables).and_return([])
      allow(mock_fetcher).to receive(:fetch_all)

      pipeline.refresh
      pipeline.fetch
      expect(mock_fetcher).to have_received(:fetch_all).with([])
    end
  end

  describe "#build" do
    it "delegates to Builder" do
      mock_builder = instance_double(IsoTerms::Builder)
      allow(IsoTerms::Builder).to receive(:new).and_return(mock_builder)
      allow(mock_builder).to receive(:build)

      pipeline.build
      expect(mock_builder).to have_received(:build)
    end
  end
end
