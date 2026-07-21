# frozen_string_literal: true

require "obp/access"

module IsoTerms
  # Fetches STS XML and raw OBP HTML from the ISO OBP for each
  # deliverable/language and caches the results on disk. Skips
  # deliverables whose XML files already exist in the cache directory.
  #
  # Cache structure:
  #   cache/ISO-19101-1-2014/en.xml
  #   cache/ISO-19101-1-2014/en.html
  #   cache/ISO-19101-1-2014/fr.xml
  #   cache/ISO-19101-1-2014/fr.html
  #
  # The OBP assigns a version segment (v1, v2, ...) per deliverable that
  # is not knowable from ISO Open Data metadata. obp-access hardcodes v1;
  # this fetcher auto-discovers the correct version by probing v1..v5.
  class Fetcher
    DEFAULT_LANGUAGES = %w[en fr].freeze
    MAX_VERSION = 5

    attr_reader :cache_dir, :languages

    def initialize(cache_dir, languages: DEFAULT_LANGUAGES)
      @cache_dir = cache_dir
      @languages = languages
    end

    def fetch_all(deliverables)
      FileUtils.mkdir_p(cache_dir)

      total = deliverables.size
      deliverables.each_with_index do |deliverable, i|
        fetch_deliverable(deliverable, i + 1, total)
      end
    end

    def xml_files(language)
      Dir.glob(File.join(cache_dir, "**", "#{language}.xml")).sort
    end

    def cached_dirs
      Dir.glob(File.join(cache_dir, "*")).select { |p| File.directory?(p) }
    end

    private

    def fetch_deliverable(deliverable, index, total)
      langs = deliverable.languages & languages
      return if langs.empty?

      dir = cache_path_for(deliverable)
      langs.each do |lang|
        path = File.join(dir, "#{lang}.xml")
        if File.exist?(path)
          puts "[#{index}/#{total}] #{deliverable.reference} (#{lang}) — cached"
          next
        end

        puts "[#{index}/#{total}] #{deliverable.reference} (#{lang}) — fetching..."
        base_urn = deliverable.to_urn(language: lang).to_s
        result = fetch_with_version_retry(base_urn)
        if result
          xml, html = result
          FileUtils.mkdir_p(dir)
          File.write(path, xml)
          File.write(File.join(dir, "#{lang}.html"), html) if html
          puts "[#{index}/#{total}] #{deliverable.reference} (#{lang}) — OK"
        else
          puts "[#{index}/#{total}] #{deliverable.reference} (#{lang}) — not available on OBP"
        end
      end
    rescue StandardError => e
      puts "[#{index}/#{total}] #{deliverable.reference} — FAILED: #{e.message}"
    end

    def fetch_with_version_retry(base_urn)
      (1..MAX_VERSION).each do |v|
        urn = base_urn.sub(/:v\d+:/, ":v#{v}:")
        begin
          access = Obp::Access.fetch(urn)
          xml = access.to_xml(pretty: true)
          html = access.html
          return [xml, html]
        rescue RuntimeError
          # "OBP content not found" — try next version
        end
      end
      nil
    end

    def cache_path_for(deliverable)
      File.join(cache_dir, deliverable.reference.gsub(%r{[/:\s]}, "-"))
    end
  end
end
