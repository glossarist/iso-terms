# 07 — Specs coverage for new code paths

## Why

Coverage gaps after the recent changes:

- `TableTermMapper` has no specs of its own.
- `Builder` table-only / STS+table / multi-language table branches are
  exercised only via pipeline_spec.
- `Fetcher` HTML caching path is untested.
- `SourceRef` (TODO 04) and `Sts::TermReader` (TODO 05) will be new.

The user's global rule: every public method has specs, every
behavioural edge case covered.

## Scope

- New spec files:
  - `spec/iso_terms/table_term_mapper_spec.rb`
  - `spec/iso_terms/source_ref_spec.rb`
  - `spec/iso_terms/source_rewriter_spec.rb`
  - `spec/iso_terms/sts/term_reader_spec.rb`
  - `spec/iso_terms/sts/concept_builder_spec.rb`
  - `spec/iso_terms/dataset_identity_spec.rb`
  - `spec/iso_terms/layout_spec.rb`
- Existing specs extended:
  - `builder_spec.rb`: table-only deliverable, mixed STS+table,
    multi-language table merge, source-shape assertion.
  - `fetcher_spec.rb`: writes `<lang>.html` alongside `<lang>.xml`.
  - `pipeline_spec.rb`: external-cache build mode, register.yaml
    written.
- All specs use real instances (no `double()`); lightweight `Struct`
  stubs for external services only (Obp::Access fetch).

## Acceptance

- `bundle exec rspec` includes >= 90 examples (currently 66).
- Coverage of `lib/iso_terms/` >= 95% lines.
- No `double()` anywhere (per global rule).
- `verify_partial_doubles = true` stays on.

## Files

- `spec/iso_terms/table_term_mapper_spec.rb` (new)
- `spec/iso_terms/source_ref_spec.rb` (new)
- `spec/iso_terms/source_rewriter_spec.rb` (new)
- `spec/iso_terms/sts/term_reader_spec.rb` (new)
- `spec/iso_terms/sts/concept_builder_spec.rb` (new)
- `spec/iso_terms/dataset_identity_spec.rb` (new)
- `spec/iso_terms/layout_spec.rb` (new)
- `spec/iso_terms/builder_spec.rb` (extend)
- `spec/iso_terms/fetcher_spec.rb` (extend)
- `spec/iso_terms/pipeline_spec.rb` (extend)
- `spec/fixtures/sts/sample-terminology.xml` (new)
- `spec/fixtures/obp/sample-table.html` (new)

## Depends on

- 04-concept-model-attribution.md
- 05-sts-ruby-direct-integration.md
- 06-dataset-register-yaml.md
