# frozen_string_literal: true

module IsoTerms
  # Value object owning the filesystem layout for a pipeline run.
  # Owns four paths: catalog, cache, dataset, and (optionally) an
  # external html root when the build is reading from a sibling
  # scrape-output directory rather than the local cache/.
  #
  # Centralising these paths removes the per-class File.join cascade
  # and lets us express "read XML from cache/, HTML from
  # ../mn/iso-obp-data/html" as a value instead of an if/else.
  class Layout
    attr_reader :root_dir, :catalog_dir, :cache_dir, :dataset_dir, :html_dir

    # @param root_dir [String] working directory
    # @param html_dir [String, nil] external html root; if nil, html
    #   files are looked up inside cache_dir
    def initialize(root_dir:, html_dir: nil)
      @root_dir = File.expand_path(root_dir)
      @catalog_dir = File.join(@root_dir, "catalog")
      @cache_dir = File.join(@root_dir, "cache")
      @dataset_dir = File.join(@root_dir, "dataset")
      @html_dir = html_dir && File.expand_path(html_dir)
    end

    # @param ref [String] deliverable reference, e.g. "ISO 19101-1:2014"
    # @return [String] the per-deliverable directory under cache/
    def deliverable_cache_dir(ref)
      File.join(cache_dir, safe_dirname(ref))
    end

    # @param ref [String] deliverable reference
    # @return [String, nil] the per-deliverable html directory, either
    #   inside cache/ or in the external html root; nil when html_dir
    #   is unset
    def deliverable_html_dir(ref)
      base = html_dir || cache_dir
      File.join(base, safe_dirname(ref))
    end

    def external_html?
      !html_dir.nil?
    end

    private

    # Same convention as Builder/Fetcher: replace /, :, whitespace with -.
    def safe_dirname(ref)
      ref.to_s.gsub(%r{[/:\s]}, "-")
    end
  end
end
