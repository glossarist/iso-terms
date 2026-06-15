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
        expect(all_content).to include("19101-1:2014:3.1")
      end

      it "uses identifier-based filenames with colons replaced" do
        builder.build
        yaml_files = Dir.glob(File.join(dataset_dir, "*.yaml"))
        filenames = yaml_files.map { |f| File.basename(f) }
        expect(filenames).to include("19101-1_2014_3.1.yaml")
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
  end
end
