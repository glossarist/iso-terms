# frozen_string_literal: true

module IsoTerms
  # Value object carrying the dataset-level identity declared in
  # `register.yaml` at the dataset root. The concept-model spec
  # requires every dataset to declare a URN so cross-dataset
  # relationship edges can reference concepts in this dataset from
  # outside.
  #
  # Default URN is `urn:iso:std:iso:terms` (the iso-terms dataset for
  # ISO-published terminology). Downstream tools like TC 204 Geolexica
  # override with their own URN (e.g. `urn:iso:std:iso:14812`).
  class DatasetIdentity
    DEFAULT_URN = "urn:iso:std:iso:terms"
    DEFAULT_NAME = "ISO terminology (Glossarist dataset)"
    DEFAULT_PUBLISHER = "ISO"

    attr_reader :urn, :name, :publisher, :version, :languages

    # @param urn [String] dataset URN, e.g. "urn:iso:std:iso:terms"
    # @param name [String] human-readable dataset name
    # @param publisher [String] publisher / register owner
    # @param version [String] dataset version (typically iso-terms gem version)
    # @param languages [Array<String>] ISO 639-2 language codes (eng, fra, ...)
    def initialize(urn: DEFAULT_URN, name: DEFAULT_NAME,
                   publisher: DEFAULT_PUBLISHER, version:,
                   languages:)
      @urn = urn
      @name = name
      @publisher = publisher
      @version = version
      @languages = languages
      freeze
    end

    # @return [Hash] register.yaml payload per concept-model spec
    def to_h
      {
        "urn" => urn,
        "name" => name,
        "publisher" => publisher,
        "version" => version,
        "languages" => languages,
      }
    end

    def ==(other)
      other.is_a?(self.class) && to_h == other.to_h
    end
    alias_method :eql?, :==

    def hash
      [self.class, to_h].hash
    end
  end
end
