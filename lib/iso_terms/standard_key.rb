# frozen_string_literal: true

require "pubid"

module IsoTerms
  # The standard-identifier portion of an ISO/IEC concept ID.
  #
  # Wraps a parsed Pubid::Iso::Identifier to expose the canonical
  # concept-ID-prefix form used by iso-terms. Pubid handles every
  # ISO/IEC/ISO-IEC/ISO-IEEE variant and the long tail of typed
  # prefixes (TS, TR, PAS, R, Guide, IWA); we just translate the
  # parsed object into the iso-terms canonical key.
  #
  # Canonical form is consistent: the publisher is ALWAYS present
  # (slash → dash), so every concept ID begins with its publisher:
  #
  #   "ISO 19101-1:2014"      → "ISO-19101-1:2014"
  #   "ISO/TS 19130-2:2014"   → "ISO-TS-19130-2:2014"
  #   "IEC 62430:2019"        → "IEC-62430:2019"
  #   "ISO/IEC 12207:2017"    → "ISO-IEC-12207:2017"
  #   "ISO/IEC/IEEE 80005-2"  → "ISO-IEC-IEEE-80005-2:2016"
  #   "ISO/PAS 18940-1:2025"  → "ISO-PAS-18940-1:2025"
  #   "ISO/R 305:1963"        → "ISO-R-305:1963"
  class StandardKey
    class ParseError < StandardError; end

    attr_reader :identifier

    # @param source_ref [String, #to_s] e.g. "ISO 19101-1:2014"
    # @return [StandardKey]
    # @raise [ParseError] if +source_ref+ is not a recognized ISO/IEC reference
    def self.parse(source_ref)
      normalized = source_ref.to_s.gsub(/[\s ]+/, " ").strip
      new(Pubid::Iso.parse(normalized))
    rescue ArgumentError, StandardError => e
      raise ParseError, "unrecognized ISO/IEC source reference: " \
                        "#{source_ref.inspect} (#{e.message})"
    end

    def initialize(identifier)
      @identifier = identifier
      freeze
    end

    # Canonical string form used to prefix concept IDs.
    def to_s
      parts = prefix_parts
      parts << "#{number_and_part}:#{year}"
      parts.join("-")
    end

    # Filesystem-safe form: colons replaced with underscores.
    def file_safe
      to_s.tr(":", "_")
    end

    def ==(other)
      other.is_a?(self.class) && to_s == other.to_s
    end
    alias_method :eql?, :==

    def hash
      [self.class, to_s].hash
    end

    private

    # Pubid-derived components used to build the canonical prefix.
    def publisher
      identifier.publisher.publisher.to_s
    end

    def copublishers
      identifier.publisher.copublisher.to_a
    end

    def type_abbr
      identifier.type&.abbr.to_s
    end

    def number_and_part
      main = identifier.number.to_s
      parts = [main]
      parts << identifier.part.to_s if identifier.part&.value
      parts << identifier.subpart.to_s if identifier.subpart&.value
      parts.reject(&:empty?).join("-")
    end

    def year
      identifier.date&.year.to_s
    end

    # Returns the prefix tokens that appear before "NUMBER:YEAR" in
    # the canonical form. The publisher is always present; the type
    # abbr (TS, TR, PAS, R, Guide, IWA) is included when set; every
    # slash-separated joint publisher becomes its own dash-segment.
    def prefix_parts
      tokens = [publisher]
      tokens << type_abbr unless type_abbr.empty?
      tokens.concat(copublishers)
      tokens.map { |p| p.to_s.tr("/", "-") }
    end
  end
end
