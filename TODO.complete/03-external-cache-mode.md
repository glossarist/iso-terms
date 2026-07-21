# 03 — Build dataset from external cache (iso-obp-data)

## Why

The Pipeline currently assumes a single `cache/` directory that holds
both `.xml` and `.html` per deliverable. The bulk-scraped content
lives in a sibling repo (`iso-obp-data/`) with separate `html/` and
`xml/` roots. We need to build a Glossarist dataset directly from that
external cache without copying files into `cache/`.

## Scope

- Introduce `IsoTerms::Layout` value object: owns paths to
  `catalog/`, `cache/`, `dataset/` and the (optional) external html
  root.
- `Builder` takes a `Layout` (or two path pairs) instead of a single
  `cache_dir`. Each deliverable's html+xml pair may live in two
  different roots.
- New CLI command: `iso-terms build-from-external --html <dir> --xml <dir>
  --out <dir>` that skips Catalog/Fetcher and runs only the Builder.
- Pipeline gains `Pipeline.build_from_external(html_dir:, xml_dir:)`
  entry point.

## Acceptance

- `iso-terms build-from-external --html ../mn/iso-obp-data/html --xml
  ../mn/iso-obp-data/xml --out dataset-all` produces a Glossarist
  dataset spanning every deliverable in iso-obp-data.
- Builder specs cover the split html/xml layout.
- Pipeline spec covers the new entry point.

## Files

- `lib/iso_terms/layout.rb` (new — value object)
- `lib/iso_terms.rb` (autoload Layout)
- `lib/iso_terms/builder.rb` (accept Layout)
- `lib/iso_terms/pipeline.rb` (new `build_from_external` class method)
- `lib/iso_terms/cli.rb` (new `build-from-external` command)
- `spec/iso_terms/layout_spec.rb` (new)
- `spec/iso_terms/builder_spec.rb` (split-layout case)
- `spec/iso_terms/pipeline_spec.rb` (external-build case)
- `README.adoc`

## Depends on

- 02-all-committees-default.md (so the build isn't filtered)
