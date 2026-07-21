# frozen_string_literal: true

require "glossarist"
require "glossarist/sts"
require "nokogiri"
require "obp/access"

module IsoTerms
  class Builder
    attr_reader :cache_dir, :dataset_dir, :identity, :html_root

    # @param cache_dir [String] directory containing deliverable subdirs
    #   with .xml files (also used for .html when html_root is nil)
    # @param dataset_dir [String] destination directory for grouped YAML
    # @param identity [DatasetIdentity, nil] dataset-level metadata
    #   written to register.yaml; nil skips the register
    # @param html_root [String, nil] external html/ root; when set,
    #   deliverable .html files are read from there instead of cache_dir
    def initialize(cache_dir, dataset_dir, identity: nil, html_root: nil)
      @cache_dir = cache_dir
      @dataset_dir = dataset_dir
      @identity = identity
      @html_root = html_root
    end

    def build
      collection = Glossarist::ManagedConceptCollection.new(
        file_key: ->(concept) { concept.data.id.tr(":", "_") }
      )
      dirs = cached_deliverable_dirs

      if dirs.empty?
        puts "No cached XML files found. Run 'fetch' first."
        return
      end

      puts "Building dataset from #{dirs.size} deliverables..."
      dirs.each { |dir| merge_deliverable(collection, dir) }
      SourceRewriter.new.rewrite(collection)

      FileUtils.rm_rf(dataset_dir)
      FileUtils.mkdir_p(dataset_dir)
      collection.save_grouped_concepts_to_files(dataset_dir)
      write_register
      puts "Dataset saved to #{dataset_dir} (#{collection.count} concepts)"
    end

    private

    def write_register
      return unless identity

      require "yaml"
      path = File.join(dataset_dir, "register.yaml")
      File.write(path, YAML.dump(identity.to_h))
    end

    def cached_deliverable_dirs
      Dir.glob(File.join(cache_dir, "*")).select { |p| File.directory?(p) }
    end

    def merge_deliverable(collection, dir)
      xml_files = Dir.glob(File.join(dir, "*.xml")).sort
      return if xml_files.empty?

      deliverable_name = File.basename(dir)
      html_dir = html_root ? File.join(html_root, deliverable_name) : dir
      html_files = Dir.glob(File.join(html_dir, "*.html")).sort

      source_ref = extract_source_ref(xml_files.first)
      return if source_ref.nil?

      index = {}
      xml_files.each { |path| merge_concepts_into(index, extract_concepts(path)) }
      html_files.each do |path|
        merge_concepts_into(index, extract_table_concepts(path, source_ref))
      end

      return if index.empty?

      std_key = StandardKey.parse(source_ref)
      index.each_value do |mc|
        mc.data.id = ConceptId.new(standard_key: std_key, term_id: mc.data.id).to_s
        collection.store(mc)
      end
    end

    def extract_source_ref(xml_path)
      return nil unless xml_path

      terms = extract_terms(xml_path)
      return terms.first.source_ref if terms.any?

      std_ref_from_xml(xml_path)
    end

    def std_ref_from_xml(xml_path)
      doc = Nokogiri::XML(File.read(xml_path))
      doc.remove_namespaces!
      node = doc.at_xpath("//std-ref[@type='dated']") || doc.at_xpath("//std-ref")
      node&.text&.gsub(/\s+/, " ")&.strip
    end

    def extract_concepts(xml_path)
      map_to_concepts(extract_terms(xml_path))
    end

    def extract_table_concepts(html_path, source_ref)
      language = File.basename(html_path, ".html")
      entries = table_term_entries(html_path)
      mapper = TableTermMapper.new
      entries.map { |entry| mapper.map(entry, language, source_ref) }
    end

    def table_term_entries(html_path)
      tables = Obp::Access::TableMapper.new(source: File.read(html_path)).tables
      Obp::Access::TableTermExtractor.new(tables:).entries
    end

    def extract_terms(xml_path)
      Glossarist::Sts::TermExtractor.new(xml_path).extract
    end

    def map_to_concepts(terms)
      mapper = Glossarist::Sts::TermMapper.new
      terms.map { |term| mapper.map(term) }
    end

    def merge_concepts_into(index, concepts)
      concepts.each do |mc|
        key = mc.data.id
        existing = index[key]
        if existing
          merge_localizations(existing, mc)
        else
          index[key] = mc
        end
      end
    end

    def merge_localizations(target, source)
      source.localizations.each do |l10n|
        target.add_localization(l10n) if target.localization(l10n.language_code).nil?
      end
    end
  end
end
