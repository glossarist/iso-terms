# frozen_string_literal: true

module IsoTerms
  # The standard-identifier portion of an ISO/IEC concept ID.
  #
  # Parses source references like "ISO 19101-1:2014", "ISO/TS
  # 19130-2:2014", "IEC 62430:2019", or "ISO/IEC 12207:2017" into a
  # value object that formats the canonical key used to prefix concept
  # identifiers in this library's dataset.
  #
  # The canonical form drops the bare "ISO" publisher (it's the
  # implied default) but keeps every other publisher/type prefix so
  # the concept ID stays unambiguous:
  #
  #   "ISO 19101-1:2014"      → "19101-1:2014"
  #   "ISO/TS 19130-2:2014"   → "TS-19130-2:2014"
  #   "IEC 62430:2019"        → "IEC-62430:2019"
  #   "ISO/IEC 12207:2017"    → "ISO-IEC-12207:2017"
  #   "ISO/PAS 18940-1:2025"  → "PAS-18940-1:2025"
  #   "ISO/R 305:1963"        → "R-305:1963"
  class StandardKey
    class ParseError < StandardError; end

    # Recognised single-publisher prefixes (other than bare ISO).
    PUBLISHERS = %w[ISO/IEC IEC].freeze

    # Recognised ISO + type-modifier prefixes. The bare "ISO" prefix
    # is special-cased in #prefix_parts because it disappears from
    # the canonical form entirely.
    TYPE_PREFIXES = %w[TS TR PAS R Guide IWA].freeze

    PATTERN = /\A(ISO\/IEC|ISO\/TS|ISO\/TR|ISO\/PAS|ISO\/R|ISO\/Guide|ISO\/IWA|ISO|IEC)\s+(\d+(?:-\d+)*):(\d+)\z/.freeze

    attr_reader :publisher, :type_prefix, :number, :year

    def initialize(publisher:, type_prefix:, number:, year:)
      @publisher = publisher
      @type_prefix = type_prefix
      @number = number
      @year = year
      freeze
    end

    # @param source_ref [String, #to_s] e.g. "ISO 19101-1:2014"
    # @return [StandardKey]
    # @raise [ParseError] if +source_ref+ is not a recognized ISO/IEC reference
    def self.parse(source_ref)
      match = source_ref.to_s.match(PATTERN) or
        raise ParseError, "unrecognized ISO/IEC source reference: #{source_ref.inspect}"

      publisher, type_prefix = classify_publisher(match[1])
      new(publisher: publisher, type_prefix: type_prefix,
          number: match[2], year: match[3])
    end

    # Maps a raw publisher prefix from the regex (e.g. "ISO/TS",
    # "ISO/IEC") into a (publisher, type_prefix) tuple. Bare "ISO"
    # produces ("ISO", nil) — the canonical form drops it entirely.
    # ISO/<TYPE> splits into ("ISO", type). ISO/IEC stays as the
    # compound publisher ("ISO/IEC", nil) — IEC is a co-publisher,
    # not a type modifier.
    #
    # @return [Array(String, String, String)] (publisher, type_prefix)
    def self.classify_publisher(raw)
      case raw
      when "ISO"        then ["ISO", nil]
      when "IEC"        then ["IEC", nil]
      when "ISO/IEC"    then ["ISO/IEC", nil]
      when %r{^ISO/(.+)$} then ["ISO", Regexp.last_match(1)]
      else                   [raw, nil]
      end
    end
    private_class_method :classify_publisher

    # Canonical string form used to prefix concept IDs.
    #   "ISO 19101-1:2014"     → "19101-1:2014"
    #   "ISO/TS 19130-2:2014"  → "TS-19130-2:2014"
    #   "IEC 62430:2019"       → "IEC-62430:2019"
    #   "ISO/IEC 12207:2017"   → "ISO-IEC-12207:2017"
    def to_s
      parts = prefix_parts + ["#{number}:#{year}"]
      parts.join("-")
    end

    # Filesystem-safe form: "/" and ":" replaced with "_" and "-".
    def file_safe
      to_s.tr(":/", "_-")
    end

    def ==(other)
      other.is_a?(self.class) &&
        publisher == other.publisher &&
        type_prefix == other.type_prefix &&
        number == other.number &&
        year == other.year
    end
    alias_method :eql?, :==

    def hash
      [self.class, publisher, type_prefix, number, year].hash
    end

    private

    def prefix_parts
      return [] if publisher == "ISO" && type_prefix.nil?
      return [type_prefix] if publisher == "ISO"
      return [publisher.tr("/", "-")] if type_prefix.nil?

      [publisher.tr("/", "-"), type_prefix]
    end
  end
end
