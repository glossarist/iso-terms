# frozen_string_literal: true

module IsoTerms
  # Pass over a Glossarist::ManagedConceptCollection that rewrites
  # every ConceptSource origin to the concept-model Citation::Ref
  # shape ({ source:, id: }).
  #
  # Glossarist's STS TermMapper and our own TableTermMapper (prior to
  # SourceRef) emit `ref: <string>` or `ref: { source: <string> }`
  # where the string is the full citation. The concept-model requires
  # `ref: { source: <publisher>, id: <doc-id> }` so that inline
  # `{{cite:id,render term}}` resolution can split the citation back
  # into its parts.
  #
  # Idempotent: running twice is safe — once the ref is a SourceRef,
  # re-running passes through unchanged.
  class SourceRewriter
    # @param collection [Glossarist::ManagedConceptCollection]
    # @return [Glossarist::ManagedConceptCollection] the same instance,
    #   mutated in place
    def rewrite(collection)
      collection.each { |concept| rewrite_concept(concept) }
      collection
    end

    # Rewrite a single concept in place. Used by streaming build paths
    # that don't have a collection to pass.
    def rewrite_concept_in_place(concept)
      rewrite_concept(concept)
    end

    private

    def rewrite_concept(concept)
      rewrite_sources_at(concept.data.sources)
      concept.localizations.each_value { |l10n| rewrite_localization(l10n) }
    end

    def rewrite_localization(l10n)
      rewrite_sources_at(l10n.data.sources)
      l10n.data.terms&.each { |term| rewrite_sources_at(term.sources) }
    end

    def rewrite_sources_at(sources)
      return if sources.nil? || sources.empty?

      sources.each { |source| rewrite_source(source) }
    end

    # Rebuilds the source's origin.ref as a { source:, id: } pair. If
    # the ref already has both parts set, this is a no-op; otherwise
    # the existing single-string value is parsed via SourceRef.
    def rewrite_source(source)
      origin = source.origin
      return unless origin

      ref = origin.ref
      return unless ref

      if ref.id.nil? || ref.id.empty?
        parsed = SourceRef.new(ref.source.to_s)
        ref.source = parsed.publisher
        ref.id = parsed.id unless parsed.id.nil? || parsed.id.empty?
      end
    end
  end
end
