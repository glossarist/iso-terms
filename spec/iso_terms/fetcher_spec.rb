# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe IsoTerms::Fetcher do
  let(:tmpdir) { Dir.mktmpdir("iso_terms-fetcher-spec") }
  let(:cache_dir) { File.join(tmpdir, "cache") }
  let(:fetcher) { described_class.new(cache_dir) }

  after { FileUtils.rm_rf(tmpdir) }

  let(:deliverable_data) do
    {
      "id" => 99,
      "deliverableType" => "IS",
      "supplementType" => nil,
      "reference" => "ISO 99999:2025",
      "title" => { "en" => "Test" },
      "publicationDate" => "2025-01-01",
      "edition" => 1,
      "icsCode" => ["35.240.70"],
      "ownerCommittee" => "ISO/TC 211",
      "currentStage" => 9599,
      "replaces" => nil,
      "replacedBy" => nil,
      "languages" => %w[en fr],
      "pages" => { "en" => 10 },
      "scope" => { "en" => nil },
    }
  end

  let(:deliverable) { Obp::Access::Deliverable.new(deliverable_data) }

  describe "#fetch_all" do
    it "skips deliverables whose XML files already exist in cache" do
      FileUtils.mkdir_p(File.join(cache_dir, "ISO-99999-2025"))
      File.write(File.join(cache_dir, "ISO-99999-2025", "en.xml"), "<stub/>")
      File.write(File.join(cache_dir, "ISO-99999-2025", "fr.xml"), "<stub/>")

      expect(Obp::Access).not_to receive(:fetch)

      fetcher.fetch_all([deliverable])
    end

    it "fetches and caches STS XML and HTML via obp-access" do
      mock_access = instance_double("Obp::Access")
      allow(Obp::Access).to receive(:fetch).and_return(mock_access)
      allow(mock_access).to receive(:to_xml).with(pretty: true).and_return("<standard><stub/></standard>")
      allow(mock_access).to receive(:html).and_return("<div class=\"sts-standard\">stub</div>")

      fetcher.fetch_all([deliverable])

      expect(File.exist?(File.join(cache_dir, "ISO-99999-2025", "en.xml"))).to be true
      expect(File.exist?(File.join(cache_dir, "ISO-99999-2025", "en.html"))).to be true
      expect(File.exist?(File.join(cache_dir, "ISO-99999-2025", "fr.xml"))).to be true
      expect(File.exist?(File.join(cache_dir, "ISO-99999-2025", "fr.html"))).to be true
    end

    it "only fetches target languages (en, fr) by default" do
      data_ru = deliverable_data.merge("languages" => %w[en fr ru])
      deliverable_ru = Obp::Access::Deliverable.new(data_ru)

      mock_access = instance_double("Obp::Access")
      allow(Obp::Access).to receive(:fetch).and_return(mock_access)
      allow(mock_access).to receive(:to_xml).with(pretty: true).and_return("<standard/>")
      allow(mock_access).to receive(:html).and_return("<div class=\"sts-standard\"/>")

      fetcher.fetch_all([deliverable_ru])

      expect(File.exist?(File.join(cache_dir, "ISO-99999-2025", "en.xml"))).to be true
      expect(File.exist?(File.join(cache_dir, "ISO-99999-2025", "fr.xml"))).to be true
      expect(File.exist?(File.join(cache_dir, "ISO-99999-2025", "ru.xml"))).to be false
    end

    it "continues on fetch failure" do
      allow(Obp::Access).to receive(:fetch).and_raise(StandardError, "OBP error")

      expect { fetcher.fetch_all([deliverable]) }.not_to raise_error
    end
  end

  describe "custom languages" do
    let(:fetcher) { described_class.new(cache_dir, languages: %w[en ru]) }

    it "fetches the specified languages instead of the default" do
      data = deliverable_data.merge("languages" => %w[en fr ru])
      deliverable_multi = Obp::Access::Deliverable.new(data)

      mock_access = instance_double("Obp::Access")
      allow(Obp::Access).to receive(:fetch).and_return(mock_access)
      allow(mock_access).to receive(:to_xml).with(pretty: true).and_return("<standard/>")
      allow(mock_access).to receive(:html).and_return("<div class=\"sts-standard\"/>")

      fetcher.fetch_all([deliverable_multi])

      expect(File.exist?(File.join(cache_dir, "ISO-99999-2025", "en.xml"))).to be true
      expect(File.exist?(File.join(cache_dir, "ISO-99999-2025", "ru.xml"))).to be true
      expect(File.exist?(File.join(cache_dir, "ISO-99999-2025", "fr.xml"))).to be false
    end
  end

  describe "#xml_files" do
    it "returns cached XML file paths for a given language" do
      FileUtils.mkdir_p(File.join(cache_dir, "ISO-19101-1-2014"))
      File.write(File.join(cache_dir, "ISO-19101-1-2014", "en.xml"), "<xml/>")
      File.write(File.join(cache_dir, "ISO-19101-1-2014", "fr.xml"), "<xml/>")

      en = fetcher.xml_files("en")
      fr = fetcher.xml_files("fr")

      expect(en.size).to eq(1)
      expect(fr.size).to eq(1)
    end
  end
end
