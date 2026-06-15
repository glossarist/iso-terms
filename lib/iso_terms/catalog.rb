# frozen_string_literal: true

require "obp/access"

module IsoTerms
  # Loads ISO Open Data deliverable metadata and filters by
  # technical committee and/or explicit reference list.
  #
  # The full ISO metadata JSONL is cached locally. Filtering by
  # committee or references happens at load time — no re-download
  # needed when switching TCs.
  #
  # Selection modes (in priority order):
  # 1. +references:+ — exact match against reference strings
  # 2. +committee:+   — filter by owner committee (e.g., "ISO/TC 211")
  # 3. neither        — all published base deliverables
  class Catalog
    DEFAULT_COMMITTEE = "ISO/TC 211"
    PUBLISHED_STAGES = [6060, 9020, 9060, 9092, 9093, 9599].freeze
    METADATA_FILENAME = "iso_deliverables_metadata.jsonl"
    SOURCE_URL = "https://isopublicstorageprod.blob.core.windows.net/" \
                 "opendata/_latest/iso_deliverables_metadata/json/iso_deliverables_metadata.jsonl"

    attr_reader :catalog_dir, :committee, :references

    def initialize(catalog_dir, committee: DEFAULT_COMMITTEE, references: nil)
      @catalog_dir = catalog_dir
      @references = references
      @committee = references.nil? ? committee : nil
    end

    def refresh(force: false)
      download_metadata(force: force)
      load_and_filter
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

    def load_and_filter
      return unless File.exist?(metadata_path)

      raw = File.read(metadata_path)
      all = parse_jsonl(raw)
        .map { |data| Obp::Access::Deliverable.new(data) }
        .select { |d| published_base?(d) }

      @deliverables = select_deliverables(all)
      puts selection_summary(all.size)
    end

    def select_deliverables(all)
      return select_by_references(all) if @references
      return all.select { |d| d.owner_committee == @committee } if @committee
      all
    end

    def select_by_references(all)
      wanted = @references.map { |r| normalize_ref(r) }
      all.select { |d| wanted.include?(normalize_ref(d.reference)) }
    end

    def normalize_ref(ref)
      ref.to_s.upcase.gsub(/\s+/, " ").strip
    end

    def published_base?(deliverable)
      PUBLISHED_STAGES.include?(deliverable.current_stage) &&
        deliverable.supplement_type.nil? &&
        deliverable.languages.any?
    end

    def selection_summary(total_count)
      mode = if @references
               "matching #{@references.size} reference(s)"
             elsif @committee
               "from #{@committee}"
             else
               "from all committees"
             end
      "Selected #{deliverables.size} of #{total_count} deliverables #{mode}"
    end

    def load_from_cache
      load_and_filter if File.exist?(metadata_path)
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
