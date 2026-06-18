# frozen_string_literal: true

module IsoTerms
  # A concept identifier in this library's dataset: a {StandardKey} paired with
  # a term label (e.g. "3.1") sourced from the STS XML.
  #
  # The canonical string form is used as +ManagedConcept#data#id+; the
  # filesystem-safe form is used for dataset filenames.
  #
  # Example:
  #   std_key = StandardKey.parse("ISO 19101-1:2014")
  #   id = ConceptId.new(standard_key: std_key, term_id: "3.1")
  #   id.to_s         # => "19101-1:2014:3.1"
  #   id.file_safe    # => "19101-1_2014_3.1"
  class ConceptId
    attr_reader :standard_key, :term_id

    def initialize(standard_key:, term_id:)
      @standard_key = standard_key
      @term_id = term_id
    end

    # Canonical identifier form stored as +ManagedConcept#data#id+.
    def to_s
      "#{standard_key}:#{term_id}"
    end

    # Filesystem-safe form: colons replaced with underscores throughout.
    def file_safe
      "#{standard_key.file_safe}_#{term_id}"
    end
  end
end
