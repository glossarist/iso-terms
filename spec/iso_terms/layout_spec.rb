# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe IsoTerms::Layout do
  let(:root_dir) { Dir.mktmpdir("iso_terms-layout-spec") }

  after { FileUtils.rm_rf(root_dir) }

  describe "default layout" do
    subject(:layout) { described_class.new(root_dir: root_dir) }

    it "anchors catalog/cache/dataset under the root" do
      expect(layout.catalog_dir).to eq(File.join(root_dir, "catalog"))
      expect(layout.cache_dir).to eq(File.join(root_dir, "cache"))
      expect(layout.dataset_dir).to eq(File.join(root_dir, "dataset"))
    end

    it "uses cache_dir as the html root when none is given" do
      expect(layout.external_html?).to be false
      deliverable_html = layout.deliverable_html_dir("ISO 19101-1:2014")
      expect(deliverable_html).to eq(File.join(layout.cache_dir, "ISO-19101-1-2014"))
    end

    it "escapes /, :, and whitespace in deliverable dirnames" do
      expect(layout.deliverable_cache_dir("ISO/TS 19130-2:2014"))
        .to eq(File.join(layout.cache_dir, "ISO-TS-19130-2-2014"))
    end
  end

  describe "external html root" do
    let(:external_html) { File.join(root_dir, "external-html") }
    subject(:layout) { described_class.new(root_dir: root_dir, html_dir: external_html) }

    it "reports external_html? as true" do
      expect(layout.external_html?).to be true
    end

    it "routes deliverable_html_dir to the external root" do
      FileUtils.mkdir_p(File.join(external_html, "ISO-19101-1-2014"))
      deliverable_html = layout.deliverable_html_dir("ISO 19101-1:2014")
      expect(deliverable_html).to eq(File.join(external_html, "ISO-19101-1-2014"))
    end

    it "still uses cache_dir for deliverable_cache_dir" do
      deliverable_cache = layout.deliverable_cache_dir("ISO 19101-1:2014")
      expect(deliverable_cache).to eq(File.join(layout.cache_dir, "ISO-19101-1-2014"))
    end
  end
end
