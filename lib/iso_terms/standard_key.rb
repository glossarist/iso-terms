# frozen_string_literal: true

module IsoTerms
  # The standard-identifier portion of an ISO concept ID.
  #
  # Parses source references like "ISO 19101-1:2014" or "ISO/TS 19130-2:2014"
  # into a value object that formats the canonical key used to prefix concept
  # identifiers in this library's dataset.
  #
  # Examples:
  #   StandardKey.parse("ISO 19101-1:2014").to_s       # => "19101-1:2014"
  #   StandardKey.parse("ISO/TS 19130-2:2014").to_s    # => "TS-19130-2:2014"
  #   StandardKey.parse("ISO 6709:2022").file_safe     # => "6709_2022"
  class StandardKey
    class ParseError < StandardError; end

    PATTERN = /\AISO(?:\/(\p{Upper}+))? (\d+(?:-\d+)?):(\d+)\z/

    attr_reader :type_prefix, :number, :year

    def initialize(type_prefix:, number:, year:)
      @type_prefix = type_prefix
      @number = number
      @year = year
    end

    # @param source_ref [String, #to_s] e.g. "ISO 19101-1:2014"
    # @return [StandardKey]
    # @raise [ParseError] if +source_ref+ is not a recognized ISO reference
    def self.parse(source_ref)
      match = source_ref.to_s.match(PATTERN)
      raise ParseError, "unrecognized ISO source reference: #{source_ref.inspect}" unless match

      new(type_prefix: match[1], number: match[2], year: match[3])
    end

    # Canonical string form used to prefix concept IDs.
    #   "ISO 19101-1:2014"     → "19101-1:2014"
    #   "ISO/TS 19130-2:2014"  → "TS-19130-2:2014"
    def to_s
      type_prefix ? "#{type_prefix}-#{number}:#{year}" : "#{number}:#{year}"
    end

    # Filesystem-safe form: colons replaced with underscores.
    #   "19101-1:2014"     → "19101-1_2014"
    #   "TS-19130-2:2014"  → "TS-19130-2_2014"
    def file_safe
      to_s.tr(":", "_")
    end
  end
end
