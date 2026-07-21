# frozen_string_literal: true

require_relative "../spec_helper"
require "obp/access"

RSpec.describe IsoTerms::Pipeline do
  let(:tmpdir) { Dir.mktmpdir("iso_terms-pipeline-spec") }

  after { FileUtils.rm_rf(tmpdir) }

  describe "#initialize" do
    it "sets catalog, cache, and dataset directories under root" do
      pipeline = described_class.new(root_dir: tmpdir)
      expect(pipeline.catalog_dir).to eq(File.join(tmpdir, "catalog"))
      expect(pipeline.cache_dir).to eq(File.join(tmpdir, "cache"))
      expect(pipeline.dataset_dir).to eq(File.join(tmpdir, "dataset"))
    end

    it "defaults to all committees and en, fr" do
      pipeline = described_class.new(root_dir: tmpdir)
      expect(pipeline.committee).to be_nil
      expect(pipeline.languages).to eq(%w[en fr])
      expect(pipeline.references).to be_nil
    end

    it "accepts a custom committee" do
      pipeline = described_class.new(root_dir: tmpdir, committee: "ISO/TC 204")
      expect(pipeline.committee).to eq("ISO/TC 204")
    end

    it "accepts custom languages" do
      pipeline = described_class.new(root_dir: tmpdir, languages: %w[en ru])
      expect(pipeline.languages).to eq(%w[en ru])
    end

    it "sets committee to nil when references are provided" do
      pipeline = described_class.new(root_dir: tmpdir,
                                     committee: "ISO/TC 204",
                                     references: ["ISO 19115-1:2014"])
      expect(pipeline.committee).to be_nil
      expect(pipeline.references).to eq(["ISO 19115-1:2014"])
    end
  end

  describe "#refresh" do
    it "populates catalog deliverables from cached metadata" do
      setup_catalog_fixture(tmpdir)

      pipeline = described_class.new(root_dir: tmpdir)
      pipeline.refresh

      expect { pipeline.status }.to output(/Catalog:\s+\d+ deliverables/).to_stdout
    end
  end

  describe "#fetch" do
    it "fetches and caches STS XML for catalog deliverables" do
      setup_catalog_fixture(tmpdir)
      stub_obp_access_response("<standard/>")

      pipeline = described_class.new(root_dir: tmpdir)
      pipeline.refresh
      pipeline.fetch

      cached = Dir.glob(File.join(tmpdir, "cache", "**", "*.xml"))
      expect(cached).not_to be_empty
    end
  end

  describe "#build" do
    it "produces dataset YAML from cached STS XML" do
      cache_dir = File.join(tmpdir, "cache", "ISO-19101-1-2014")
      FileUtils.mkdir_p(cache_dir)
      File.write(File.join(cache_dir, "en.xml"), minimal_sts_xml)

      pipeline = described_class.new(root_dir: tmpdir)
      pipeline.build

      yaml_files = Dir.glob(File.join(tmpdir, "dataset", "*.yaml"))
      expect(yaml_files.size).to be_positive
      expect(File.read(yaml_files.first)).to include("ISO-19101-1:2014:3.1")
    end

    it "writes register.yaml at the dataset root" do
      cache_dir = File.join(tmpdir, "cache", "ISO-19101-1-2014")
      FileUtils.mkdir_p(cache_dir)
      File.write(File.join(cache_dir, "en.xml"), minimal_sts_xml)

      pipeline = described_class.new(root_dir: tmpdir)
      pipeline.build

      register = File.join(tmpdir, "dataset", "register.yaml")
      expect(File).to exist(register)
      contents = File.read(register)
      expect(contents).to include("urn:iso:std:iso:terms")
      expect(contents).to include("version:")
    end
  end

  def setup_catalog_fixture(root)
    catalog_dir = File.join(root, "catalog")
    FileUtils.mkdir_p(catalog_dir)
    FileUtils.cp(sample_catalog_path,
                 File.join(catalog_dir, IsoTerms::Catalog::METADATA_FILENAME))
  end

  def stub_obp_access_response(xml, html = "<div class=\"sts-standard\"/>")
    allow(Obp::Access).to receive(:fetch).and_return(StubResponse.new(xml, html))
  end

  def minimal_sts_xml
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <standard xmlns="https://www.niso-sts.org/standard" xmlns:tbx="urn:iso:std:iso:30042:ed-2">
        <front>
          <iso-meta>
            <std-ref type="dated">ISO 19101-1:2014</std-ref>
          </iso-meta>
        </front>
        <body>
          <sec>
            <term-sec id="sec_3.1">
              <label>3.1</label>
              <tbx:termEntry id="term_3.1">
                <tbx:langSet xml:lang="en">
                  <tbx:definition><p>reference model for geographic information</p></tbx:definition>
                  <tbx:tig>
                    <tbx:term>geographic information</tbx:term>
                    <tbx:termType>fullForm</tbx:termType>
                    <tbx:normativeAuthorization value="preferredTerm"/>
                  </tbx:tig>
                </tbx:langSet>
              </tbx:termEntry>
            </term-sec>
          </sec>
        </body>
      </standard>
    XML
  end

  StubResponse = Struct.new(:xml, :html) do
    def to_xml(pretty: false)
      xml
    end
  end
end
