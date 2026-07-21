# frozen_string_literal: true

require "yaml"

module IsoTerms
  # Streaming writer for Glossarist concept YAML files. Each concept
  # is serialised and written to its own `<file_safe>.yaml file under
  # the dataset root; concepts are never accumulated in memory across
  # the build.
  #
  # When a concept with the same ID has already been written (because
  # it appeared in multiple deliverables, possibly in different
  # languages), the existing file is loaded, the new localizations
  # are merged, and the file is rewritten. This is rare and the O(N)
  # load-merge-write per occurrence is acceptable.
  class DatasetWriter
    attr_reader :dataset_dir

    def initialize(dataset_dir)
      @dataset_dir = dataset_dir
      FileUtils.mkdir_p(dataset_dir)
    end

    # @param concept [Glossarist::ManagedConcept] concept to persist.
    #   The concept's +data.id+ is used as the filename stem, with
    #   colons replaced by underscores. Output is a multi-document
    #   YAML stream: the parent concept followed by one document per
    #   localization (matching Glossarist's save_grouped_concepts_to_files
    #   format).
    def write(concept)
      path = path_for(concept)
      if File.exist?(path)
        merge_into_existing(concept, path)
      else
        File.write(path, yaml_stream_for(concept))
      end
    end

    # @param identity [DatasetIdentity] writes register.yaml at the
    #   dataset root.
    def write_register(identity)
      return unless identity

      File.write(File.join(dataset_dir, "register.yaml"), YAML.dump(identity.to_h))
    end

    private

    def path_for(concept)
      File.join(dataset_dir, "#{concept.data.id.tr(':', '_')}.yaml")
    end

    def merge_into_existing(concept, path)
      existing = load_concept_stream(path)
      concept.localizations.each_value do |l10n|
        next if existing.localization(l10n.language_code)

        existing.add_localization(l10n)
      end
      File.write(path, yaml_stream_for(existing))
    end

    # Builds a multi-document YAML stream: parent concept first, then
    # one document per localization. Mirrors Glossarist's
    # ManagedConceptCollection#save_grouped_concepts_to_files output.
    def yaml_stream_for(concept)
      parts = [concept.to_yaml]
      concept.localized_concepts.each_key do |lang|
        l10n = concept.localization(lang)
        parts << l10n.to_yaml if l10n
      end
      parts.join("\n")
    end

    # Loads a multi-document YAML stream back into a ManagedConcept
    # with its localizations attached. Glossarist's from_yaml handles
    # only the parent; the l10n documents are loaded via
    # ManagedConcept#from_yaml or LocalizedConcept.of_yaml.
    def load_concept_stream(path)
      docs = YAML.load_stream(File.read(path))
      parent = Glossarist::ManagedConcept.from_yaml(docs.first.to_yaml)
      docs.drop(1).each do |doc|
        next unless doc.is_a?(Hash) && doc["data"]

        l10n = Glossarist::LocalizedConcept.of_yaml(doc)
        parent.add_localization(l10n) unless parent.localization(l10n.language_code)
      end
      parent
    end
  end
end
