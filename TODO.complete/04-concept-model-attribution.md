# 04 — Concept-model attribution (ConceptSource shape)

## Why

The current `TableTermMapper` writes sources as:

```yaml
sources:
  - status: identical
    type: authoritative
    origin:
      ref:
        source: ISO 80000-12:2019
```

Per the [concept-model](https://github.com/glossarist/concept-model), a
`ConceptSource.origin.ref` is a `Citation::Ref` with **two fields**:

```yaml
origin:
  ref:
    source: ISO          # publisher / register name
    id: "80000-12:2019"  # document id within that register
```

Mixing publisher and id into one string breaks the inline
`{{cite:id,render term}}` resolution path because the citation ref
can't be split back into its parts.

The STS TermMapper path (via glossarist/sts) already writes the same
shape, so the same fix is needed there — at the build boundary, not
inside glossarist/sts.

## Scope

- New value object `IsoTerms::SourceRef`:
  - parses `"ISO 80000-12:2019"` / `"ISO/TS 19130-2:2014"` /
    `"IEC 62430:2019"` into `(publisher, id)`.
  - serializes to `{ "source" => pub, "id" => doc_id }`.
- `IsoTerms::StandardKey` is the **filename** form (e.g.
  `TS-19130-2:2014`); `SourceRef` is the **citation** form (e.g.
  `ISO/TS 19130-2:2014`). They are NOT the same — keep both, document
  which is which.
- `TableTermMapper` writes `SourceRef` for the origin.
- `Builder` post-processes STS-mapped concepts so their sources match
  the same shape (rewrite `ref: <string>` → `ref: { source:, id: }`).
- Add `clause`/`locality` to the source from the deliverable's section
  when known.

## Acceptance

- Every concept YAML in the produced dataset has `sources` entries
  matching the concept-model shape.
- `{{cite:id}}` resolution would work for any concept (verified by a
  fixture-based spec).
- Existing TC 211 dataset YAML round-trips identically after the
  shape change.
- Specs for `SourceRef` parse + serialize.

## Files

- `lib/iso_terms/source_ref.rb` (new — value object)
- `lib/iso_terms.rb` (autoload)
- `lib/iso_terms/table_term_mapper.rb` (use SourceRef)
- `lib/iso_terms/builder.rb` (rewrite STS sources via SourceRef)
- `lib/iso_terms/source_rewriter.rb` (new — pass over concepts to
  normalize source shape; MECE separation from Builder)
- `spec/iso_terms/source_ref_spec.rb` (new)
- `spec/iso_terms/source_rewriter_spec.rb` (new)
- `spec/iso_terms/builder_spec.rb` (assertion on output shape)

## Depends on

(none — pure refactor)
