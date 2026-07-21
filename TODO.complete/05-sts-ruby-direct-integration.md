# 05 — sts-ruby direct integration in Builder

## Why

The Builder currently goes through two layers to get from STS XML to
Glossarist concepts:

```
Glossarist::Sts::TermExtractor  (glossarist gem)
        ↓ uses internally
Sts::NisoSts::Standard           (sts-ruby gem)
        ↓
Glossarist::Sts::TermMapper      (glossarist gem)
        ↓
Glossarist::ManagedConcept
```

The user wants sts-ruby to be a first-class dependency of iso-terms so
we can read STS XML directly without the glossarist/sts indirection.
This is necessary for the all-terms dataset because:

1. glossarist/sts applies TC 211-specific conventions (localized
   concept IDs, source attribution shape) that don't generalize.
2. sts-ruby gives us the full NISO STS DOM so we can map terminology
   sections ourselves with the concept-model's attribution shape
   baked in.
3. Decouples iso-terms from glossarist's STS mapper iteration speed.

## Scope

- Add `sts` (`sts-ruby` gem) as an explicit runtime dependency in
  `iso-terms.gemspec`.
- New class `IsoTerms::Sts::TermReader`:
  - wraps `Sts::NisoSts::Standard.from_xml(path)`.
  - yields `(term_label, term_text, definition, notes, examples,
  source_ref)` tuples for each `<sts-tbx-sec>` in the standard.
- New class `IsoTerms::Sts::ConceptBuilder`:
  - turns one tuple into a `Glossarist::ManagedConcept` with the
    concept-model attribution shape (replaces
    `Glossarist::Sts::TermMapper` usage).
- `Builder` switches to `TermReader` + `ConceptBuilder`.
- `Glossarist::Sts` is removed from the dependency surface (still
  used as a transitive dep through glossarist itself for
  `ManagedConcept`).

## Acceptance

- `bundle exec rspec` green; new `sts-1` fixture (a real STS XML
  extract) round-trips through `TermReader` to the expected concept
  YAML.
- Glossarist concept output for a sample deliverable is identical
  (modulo source-shape improvements from TODO 04) to the previous
  glossarist/sts path.
- `IsoTerms::Sts::TermReader` and `ConceptBuilder` each have spec
  files.
- README updated to reflect sts-ruby as the STS parser.

## Files

- `iso-terms.gemspec` (add `sts` dep)
- `Gemfile` (add `sts` if local dev path needed)
- `lib/iso_terms/sts.rb` (new — sub-namespace parent)
- `lib/iso_terms/sts/term_reader.rb` (new)
- `lib/iso_terms/sts/concept_builder.rb` (new)
- `lib/iso_terms.rb` (autoload `Sts`)
- `lib/iso_terms/builder.rb` (use TermReader/ConceptBuilder)
- `spec/fixtures/sts/sample-terminology.xml` (new)
- `spec/iso_terms/sts/term_reader_spec.rb` (new)
- `spec/iso_terms/sts/concept_builder_spec.rb` (new)
- `README.adoc`

## Depends on

- 04-concept-model-attribution.md (SourceRef reused by ConceptBuilder)
