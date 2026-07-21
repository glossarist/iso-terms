# frozen_string_literal: true

require "glossarist/sts"

module IsoTerms
  # Orchestrates the three-stage pipeline:
  #
  #   catalog/  →  cache/  →  dataset/
  #   (metadata)   (STS XML)  (grouped YAML)
  #
  # Each stage is idempotent:
  # - Catalog: re-downloads JSONL only if missing or forced
  # - Fetcher: skips deliverables whose XML files already exist
  # - Builder: always rebuilds from cache (fast, no network)
  class Pipeline
    attr_reader :root_dir, :catalog_dir, :cache_dir, :dataset_dir
    attr_reader :selection, :languages, :identity

    def initialize(root_dir:, committee: nil,
                   languages: Fetcher::DEFAULT_LANGUAGES, references: nil,
                   identity: nil)
      @root_dir = File.expand_path(root_dir)
      @catalog_dir = File.join(@root_dir, "catalog")
      @cache_dir = File.join(@root_dir, "cache")
      @dataset_dir = File.join(@root_dir, "dataset")
      @selection = Selection.new(references: references, committee: committee)
      @languages = languages
      @identity = identity || default_identity
    end

    # Backward-compatible readers (README documents `pipeline.committee`
    # and `pipeline.references` as part of the public API).
    def committee
      @selection.committee
    end

    def references
      @selection.references
    end

    def run
      refresh
      fetch
      build
    end

    def refresh(force: false)
      catalog.refresh(force: force)
    end

    def fetch
      fetcher.fetch_all(catalog.deliverables)
    end

    def build
      builder.build
    end

    # Build a dataset directly from an external scrape-output
    # directory (e.g. iso-obp-data/{html,xml}). Skips Catalog and
    # Fetcher entirely — useful when the bulk scrape has already run
    # elsewhere and we just want to materialise the Glossarist YAML.
    #
    # @param html_dir [String] external html/ root
    # @param xml_dir [String] external xml/ root
    # @param out_dir [String] destination directory for the dataset
    # @param identity [DatasetIdentity, nil] optional; defaults to the
    #   pipeline's identity
    def self.build_from_external(html_dir:, xml_dir:, out_dir:,
                                 identity: nil, languages: Fetcher::DEFAULT_LANGUAGES)
      pipeline_identity = identity || DatasetIdentity.new(
        version: IsoTerms::VERSION,
        languages: languages.map { |l| Glossarist::Sts.convert_language_code(l) },
      )
      builder = Builder.new(xml_dir, out_dir,
                            html_root: html_dir,
                            identity: pipeline_identity)
      builder.build
    end

    def status
      catalog_count = catalog.deliverables.size
      cached_count = fetcher.cached_dirs.size

      puts "Pipeline status:"
      puts "  Committee:  #{@selection.committee || 'all'}"
      puts "  Languages:  #{@languages.join(', ')}"
      puts "  References: #{@selection.references.size}" if @selection.references
      puts "  Catalog:    #{catalog_count} deliverables"
      puts "  Cache:      #{cached_count} deliverables"
      @languages.each do |lang|
        count = fetcher.xml_files(lang).size
        puts "    #{lang.ljust(6)}    #{count} files"
      end
      puts "  Dataset:    #{dataset_exists? ? Dir.glob(File.join(dataset_dir, '*.yaml')).size : 0} concepts"
    end

    private

    def catalog
      @catalog ||= Catalog.new(catalog_dir, selection: @selection)
    end

    def fetcher
      @fetcher ||= Fetcher.new(cache_dir, languages: @languages)
    end

    def builder
      @builder ||= Builder.new(cache_dir, dataset_dir, identity: identity)
    end

    def dataset_exists?
      File.directory?(dataset_dir)
    end

    def default_identity
      DatasetIdentity.new(
        version: IsoTerms::VERSION,
        languages: languages.map { |l| Glossarist::Sts.convert_language_code(l) },
      )
    end
  end
end
