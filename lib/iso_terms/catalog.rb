# frozen_string_literal: true

require "obp/access"

module IsoTerms
  # Loads ISO Open Data deliverable metadata and filters by
  # technical committee and/or explicit reference list.
  #
  # The full ISO metadata JSONL is cached locally. Filtering by
  # committee or references happens at load time — no re-download
  # needed when switching TCs.
  class Catalog
    PUBLISHED_STAGES = [6060, 9020, 9060, 9092, 9093, 9599].freeze
    METADATA_FILENAME = "iso_deliverables_metadata.jsonl"
    SOURCE_URL = "https://isopublicstorageprod.blob.core.windows.net/" \
                 "opendata/_latest/iso_deliverables_metadata/json/iso_deliverables_metadata.jsonl"

    attr_reader :catalog_dir, :selection

    def initialize(catalog_dir, selection:)
      @catalog_dir = catalog_dir
      @selection = selection
    end

    def refresh(force: false)
      download_metadata(force: force)
      reload_deliverables
      self
    end

    def deliverables
      @deliverables ||= load_from_cache || []
    end

    def metadata_path
      File.join(catalog_dir, METADATA_FILENAME)
    end

    private

    def download_metadata(force: false)
      return if !force && File.exist?(metadata_path)

      FileUtils.mkdir_p(catalog_dir)
      puts "Downloading ISO Open Data catalog..."
      uri = URI(SOURCE_URL)
      response = Net::HTTP.get_response(uri)
      unless response.is_a?(Net::HTTPSuccess)
        raise "Failed to fetch catalog: #{response.code} #{response.message}"
      end

      File.write(metadata_path, response.body)
      puts "Saved to #{metadata_path} (#{response.body.size} bytes)"
    end

    def reload_deliverables
      return unless File.exist?(metadata_path)

      raw = File.read(metadata_path)
      all = parse_jsonl(raw)
        .map { |data| Obp::Access::Deliverable.new(data) }
        .select { |d| published_base?(d) }

      @deliverables = selection.apply_to(all)
      puts "Selected #{@deliverables.size} of #{all.size} deliverables #{selection.describe_mode}"
    end

    def published_base?(deliverable)
      PUBLISHED_STAGES.include?(deliverable.current_stage) &&
        deliverable.supplement_type.nil? &&
        deliverable.languages.any?
    end

    def load_from_cache
      reload_deliverables if File.exist?(metadata_path)
      @deliverables
    end

    def parse_jsonl(text)
      text.lines.filter_map do |line|
        line.strip!
        next if line.empty?

        JSON.parse(line)
      end
    end
  end
end
