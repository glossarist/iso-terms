# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe IsoTerms::Builder do
  let(:tmpdir) { Dir.mktmpdir("iso_terms-builder-spec") }
  let(:cache_dir) { File.join(tmpdir, "cache") }
  let(:dataset_dir) { File.join(tmpdir, "dataset") }
  let(:builder) { described_class.new(cache_dir, dataset_dir) }

  after { FileUtils.rm_rf(tmpdir) }

  describe "#build" do
    context "with no cached files" do
      it "reports empty cache and returns" do
        FileUtils.mkdir_p(cache_dir)
        expect { builder.build }.to output(/No cached XML/).to_stdout
      end
    end

    context "with cached STS XML" do
      before do
        FileUtils.mkdir_p(File.join(cache_dir, "ISO-19101-1-2014"))
        # Minimal STS XML with one term entry
        File.write(File.join(cache_dir, "ISO-19101-1-2014", "en.xml"), <<~XML)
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

        File.write(File.join(cache_dir, "ISO-19101-1-2014", "fr.xml"), <<~XML)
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
                    <tbx:langSet xml:lang="fr">
                      <tbx:definition><p>modèle de référence pour l'information géographique</p></tbx:definition>
                      <tbx:tig>
                        <tbx:term>information géographique</tbx:term>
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

      it "creates grouped YAML files in the dataset directory" do
        builder.build
        yaml_files = Dir.glob(File.join(dataset_dir, "*.yaml"))
        expect(yaml_files.size).to be >= 1
      end

      it "prefixes concept identifiers with standard number and year" do
        builder.build
        yaml_files = Dir.glob(File.join(dataset_dir, "*.yaml"))
        expect(yaml_files.size).to be >= 1

        all_content = yaml_files.map { |f| File.read(f) }.join
        expect(all_content).to include("iso.19101-1.2014:3.1")
      end

      it "uses identifier-based filenames with colons replaced" do
        builder.build
        yaml_files = Dir.glob(File.join(dataset_dir, "*.yaml"))
        filenames = yaml_files.map { |f| File.basename(f) }
        expect(filenames).to include("iso.19101-1.2014_3.1.yaml")
      end

      it "produces YAML with both English and French localizations" do
        builder.build
        yaml_files = Dir.glob(File.join(dataset_dir, "*.yaml"))
        expect(yaml_files.size).to be >= 1

        all_content = yaml_files.map { |f| File.read(f) }.join
        expect(all_content).to include("language_code: eng")
        expect(all_content).to include("language_code: fra")
      end
    end

    context "with cached HTML table terms" do
      before do
        FileUtils.mkdir_p(File.join(cache_dir, "ISO-80000-12-2019"))
        File.write(File.join(cache_dir, "ISO-80000-12-2019", "en.xml"), <<~XML)
          <?xml version="1.0" encoding="UTF-8"?>
          <standard xmlns="https://www.niso-sts.org/standard">
            <front>
              <iso-meta>
                <std-ref type="dated">ISO 80000-12:2019</std-ref>
              </iso-meta>
            </front>
            <body><sec id="sec_1"><label>1</label></sec></body>
          </standard>
        XML
        File.write(File.join(cache_dir, "ISO-80000-12-2019", "en.html"), <<~HTML)
          <div class="sts-standard">
            <div class="sts-section" id="toc_x_sec_3">
              <div class="sts-table-wrap" id="tab_1">
                <table>
                  <thead>
                    <tr><th>Item No.</th><th colspan="3">Quantity</th><th>Unit</th></tr>
                    <tr><th></th><th>Name</th><th>Symbol</th><th>Definition</th><th></th></tr>
                  </thead>
                  <tbody><tr><td>12-1.1</td><td>lattice vector</td><td>R</td>
                    <td>translation vector that maps the crystal lattice on itself</td><td>m</td></tr></tbody>
                </table>
              </div>
            </div>
          </div>
        HTML
      end

      it "includes table-carried terms in the dataset" do
        builder.build
        yaml_files = Dir.glob(File.join(dataset_dir, "*.yaml"))
        expect(yaml_files.size).to be >= 1

        all_content = yaml_files.map { |f| File.read(f) }.join
        expect(all_content).to include("lattice vector")
        expect(all_content).to include("translation vector that maps the crystal lattice on itself")
      end

      it "prefixes table-term identifiers with standard number and year" do
        builder.build
        yaml_files = Dir.glob(File.join(dataset_dir, "*.yaml"))
        filenames = yaml_files.map { |f| File.basename(f) }
        expect(filenames).to include("iso.80000-12.2019_12-1.1.yaml")
      end

      it "marks table terms as valid" do
        builder.build
        yaml_files = Dir.glob(File.join(dataset_dir, "*.yaml"))
        all_content = yaml_files.map { |f| File.read(f) }.join
        expect(all_content).to include("entry_status: valid")
      end
    end

    context "with both STS XML terms and HTML table terms" do
      before do
        FileUtils.mkdir_p(File.join(cache_dir, "ISO-19101-1-2014"))
        File.write(File.join(cache_dir, "ISO-19101-1-2014", "en.xml"), <<~XML)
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
        File.write(File.join(cache_dir, "ISO-19101-1-2014", "en.html"), <<~HTML)
          <div class="sts-standard">
            <div class="sts-section" id="toc_x_sec_4">
              <div class="sts-table-wrap" id="tab_2">
                <table>
                  <thead>
                    <tr><th>Item No.</th><th colspan="3">Quantity</th><th>Unit</th></tr>
                    <tr><th></th><th>Name</th><th>Symbol</th><th>Definition</th><th></th></tr>
                  </thead>
                  <tbody><tr><td>4-1</td><td>test quantity</td><td>T</td>
                    <td>a test definition</td><td>m</td></tr></tbody>
                </table>
              </div>
            </div>
          </div>
        HTML
      end

      it "includes both STS and table terms" do
        builder.build
        yaml_files = Dir.glob(File.join(dataset_dir, "*.yaml"))
        expect(yaml_files.size).to be >= 2

        all_content = yaml_files.map { |f| File.read(f) }.join
        expect(all_content).to include("geographic information")
        expect(all_content).to include("test quantity")
      end
    end
  end
end
