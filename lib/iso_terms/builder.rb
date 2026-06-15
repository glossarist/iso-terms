# frozen_string_literal: true

require "glossarist"
require "glossarist/sts"

module IsoTerms
  class Builder
    attr_reader :cache_dir, :dataset_dir

    def initialize(cache_dir, dataset_dir)
      @cache_dir = cache_dir
      @dataset_dir = dataset_dir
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

      FileUtils.rm_rf(dataset_dir)
      FileUtils.mkdir_p(dataset_dir)
      collection.save_grouped_concepts_to_files(dataset_dir)
      puts "Dataset saved to #{dataset_dir} (#{collection.count} concepts)"
    end

    private

    def cached_deliverable_dirs
      Dir.glob(File.join(cache_dir, "*")).select { |p| File.directory?(p) }
    end

    def merge_deliverable(collection, dir)
      xml_files = Dir.glob(File.join(dir, "*.xml")).sort
      return if xml_files.empty?

      primary_result = extract_with_source(xml_files.first)
      if primary_result.nil?
        puts "  #{File.basename(dir)}: no terms found, skipping"
        return
      end

      source_ref, concepts = primary_result
      index = build_concept_index(concepts)

      xml_files[1..].each { |path| merge_language(index, path) }

      std_key = parse_standard_key(source_ref)
      index.each_value do |mc|
        mc.data.id = "#{std_key}:#{mc.data.id}"
        collection.store(mc)
      end
    end

    def extract_with_source(xml_path)
      extractor = Glossarist::Sts::TermExtractor.new(xml_path)
      terms = extractor.extract
      return nil if terms.empty?

      source_ref = terms.first.source_ref
      mapper = Glossarist::Sts::TermMapper.new
      concepts = terms.map { |term| mapper.map(term) }
      [source_ref, concepts]
    end

    def build_concept_index(concepts)
      index = {}
      concepts.each do |mc|
        key = mc.data.id
        existing = index[key]
        if existing
          merge_localizations(existing, mc)
        else
          index[key] = mc
        end
      end
      index
    end

    def merge_language(index, xml_path)
      concepts = extract_concepts(xml_path)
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

    def extract_concepts(xml_path)
      extractor = Glossarist::Sts::TermExtractor.new(xml_path)
      mapper = Glossarist::Sts::TermMapper.new
      extractor.extract.map { |term| mapper.map(term) }
    end

    def merge_localizations(target, source)
      source.localizations.each do |l10n|
        target.add_localization(l10n) if target.localization(l10n.language_code).nil?
      end
    end

    # "ISO 19101-1:2014" → "19101-1:2014"
    # "ISO/TS 19130-2:2014" → "TS-19130-2:2014"
    # "ISO 6709:2022" → "6709:2022"
    def parse_standard_key(source_ref)
      match = source_ref.match(/\AISO(?:\/(\p{Upper}+))? (\d+(?:-\d+)?):(\d+)\z/)
      unless match
        puts "  WARNING: unrecognized source_ref format: #{source_ref.inspect}"
        return source_ref
      end

      type_part = match[1]
      number = match[2]
      year = match[3]

      type_part ? "#{type_part}-#{number}:#{year}" : "#{number}:#{year}"
    end
  end
end
