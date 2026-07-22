# frozen_string_literal: true

require "pubid"

module IsoTerms
  # A concept identifier in this library's dataset: a parsed
  # Pubid::Identifier paired with a term label (e.g. "3.1") sourced
  # from the STS XML.
  #
  # The canonical string form is the pubid slug + a colon-separated
  # term id (e.g. "iso.19101-1.2014:3.1"); the filesystem-safe form
  # replaces the colon with an underscore for the on-disk filename.
  #
  # Example:
  #   identifier = Pubid::Iso.parse("ISO 19101-1:2014")
  #   id = ConceptId.new(identifier:, term_id: "3.1")
  #   id.to_s         # => "iso.19101-1.2014:3.1"
  #   id.file_safe    # => "iso.19101-1.2014_3.1"
  class ConceptId
    class ParseError < StandardError; end

    attr_reader :identifier, :term_id

    # @param identifier [Pubid::Identifier] parsed publication id
    # @param term_id [String] term label like "3.1" or "3.1.1"
    def initialize(identifier:, term_id:)
      @identifier = identifier
      @term_id = term_id
    end

    # Convenience: parse a source reference string into a Pubid
    # identifier and construct the ConceptId in one step.
    #
    # @param source_ref [String] e.g. "ISO 19101-1:2014"
    # @param term_id [String]
    # @raise [ParseError] if +source_ref+ is not a recognized ISO/IEC reference
    def self.parse(source_ref, term_id:)
      identifier = Pubid::Iso.parse(normalize_source_ref(source_ref.to_s))
      new(identifier:, term_id:)
    rescue ArgumentError, StandardError => e
      raise ParseError, "unrecognized ISO/IEC source reference: " \
                        "#{source_ref.inspect} (#{e.message})"
    end

    # Canonical identifier form stored as +ManagedConcept#data#id+.
    def to_s
      "#{identifier.to_slug}:#{term_id}"
    end

    # Filesystem-safe form: colon replaced with underscore.
    def file_safe
      "#{identifier.to_slug}_#{term_id}"
    end

    def ==(other)
      other.is_a?(self.class) && to_s == other.to_s
    end
    alias_method :eql?, :==

    def hash
      [self.class, to_s].hash
    end

    # Normalises non-breaking spaces (U+00A0) sometimes carried by
    # STS std-ref text. Private; called only from .parse.
    def self.normalize_source_ref(ref)
      ref.gsub(/[\s ]+/, " ").strip
    end
    private_class_method :normalize_source_ref
  end
end
