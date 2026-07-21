# frozen_string_literal: true

require "forwardable"

module IsoTerms
  # Value object representing a citation reference (publisher + id)
  # as defined by the concept-model Citation::Ref shape.
  #
  # The "source" is the publisher or register name (e.g. "ISO", "IEC",
  # "ISO/IEC", "ISO/TS"). The "id" is the document identifier within
  # that register (e.g. "80000-12:2019", "19130-2:2014").
  #
  # Distinct from StandardKey, which is the filename-safe canonical
  # form used in concept IDs (e.g. "TS-19130-2:2014"). SourceRef is
  # the bibliographic citation form (e.g. "ISO/TS 19130-2:2014").
  class SourceRef
    PUBLISHER_PATTERNS = [
      [/^ISO\/IEC\s+/i,        "ISO/IEC"],
      [/^ISO\/TS\s+/i,         "ISO/TS"],
      [/^ISO\/TR\s+/i,         "ISO/TR"],
      [/^ISO\/PAS\s+/i,        "ISO/PAS"],
      [/^ISO\/R\s+/i,          "ISO/R"],
      [/^ISO\/ Guide\s+/i,     "ISO/Guide"],
      [/^ISO\/IWA\s+/i,        "ISO/IWA"],
      [/^IEC\s+/i,             "IEC"],
      [/^ISO\s+/i,             "ISO"],
    ].freeze

    extend Forwardable
    def_delegators :@pair, :[], :each, :each_pair, :to_h

    attr_reader :publisher, :id

    # @param ref [String, Hash{String=>String}] either the full
    #   citation string ("ISO 80000-12:2019") or a hash already in
    #   the { "source" => ..., "id" => ... } shape.
    def initialize(ref)
      case ref
      when Hash
        @publisher = ref["source"] || ref[:source]
        @id = ref["id"] || ref[:id]
      else
        @publisher, @id = split(ref.to_s)
      end
      freeze
    end

    # @return [Hash] concept-model Citation::Ref shape
    def to_h
      { "source" => publisher, "id" => id }
    end

    # Full citation string, e.g. "ISO 80000-12:2019"
    def to_s
      [publisher, id].compact.join(" ")
    end

    def ==(other)
      other.is_a?(self.class) && publisher == other.publisher && id == other.id
    end
    alias_method :eql?, :==

    def hash
      [self.class, publisher, id].hash
    end

    private

    # Splits a full reference string into publisher + id. Idiomatic ISO
    # references always carry the publisher as a prefix word; once we
    # strip that the remainder is the within-publisher id.
    def split(ref)
      return [nil, nil] if ref.empty?

      PUBLISHER_PATTERNS.each do |pattern, pub|
        next unless ref.match?(pattern)

        return [pub, ref.sub(pattern, "").strip]
      end

      # Unknown prefix: assume ISO (the dominant case) so the citation
      # still round-trips without losing information.
      ["ISO", ref.strip]
    end
  end
end
