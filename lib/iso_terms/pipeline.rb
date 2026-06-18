# frozen_string_literal: true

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
    attr_reader :selection, :languages

    def initialize(root_dir:, committee: Selection::DEFAULT_COMMITTEE,
                   languages: Fetcher::DEFAULT_LANGUAGES, references: nil)
      @root_dir = File.expand_path(root_dir)
      @catalog_dir = File.join(@root_dir, "catalog")
      @cache_dir = File.join(@root_dir, "cache")
      @dataset_dir = File.join(@root_dir, "dataset")
      @selection = Selection.new(references: references, committee: committee)
      @languages = languages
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
      @builder ||= Builder.new(cache_dir, dataset_dir)
    end

    def dataset_exists?
      File.directory?(dataset_dir)
    end
  end
end
