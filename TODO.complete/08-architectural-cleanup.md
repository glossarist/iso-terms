# 08 — Architectural cleanup: autoload + DRY + MECE

## Why

Audit pass over the codebase to remove lingering anti-patterns and
tighten the model:

- `require_relative` in library code (only `lib/iso_terms.rb` should
  load files, via autoload — it's already clean, but new code in
  TODOs 03–06 must follow).
- The Builder's `merge_deliverable` knows about both XML and HTML
  paths, version detection via Nokogiri, and merge semantics — too
  many responsibilities (MECE violation).
- `Pipeline` owns three directory paths as plain Strings (DRY
  violation — duplicated across `Builder`, `Fetcher`, `Catalog`).
- No `SourceRef` value object (TODO 04 introduces it; reuse here).
- Per-file `require "glossarist"` / `require "obp/access"` lines
  should be consolidated — the parent `iso_terms.rb` autoloads the
  classes; the gem requires should live there too.

## Scope

- Hoist all gem-level `require` calls into `lib/iso_terms.rb`; remove
  from individual class files. Exceptions: stdlib like `json`,
  `fileutils`, `net/http`, `uri` stay where used if they're optional.
- Replace `Builder`'s inline XML/HTML handling with collaborator
  objects:
  - `IsoTerms::DeliverableScanner` — yields `(xml_path, html_path)`
    pairs for one deliverable dir.
  - `IsoTerms::ConceptAggregator` — merges concepts by ID across
    languages and sources.
  - `Builder` becomes a thin orchestrator over the two.
- Replace ad-hoc `File.join(@cache_dir, ...)` calls with `Layout`
  (TODO 03).
- Replace `concept.data.id.tr(":", "_")` filename lambda with a
  `ConceptId#file_safe` method (already exists on the value object).
- Drop the `Builder#std_ref_from_xml` Nokogiri fallback — `TermReader`
  (TODO 05) handles STS parsing uniformly.

## Acceptance

- `bundle exec rspec` green; same example count or higher.
- `grep -rn "require_relative" lib/` returns zero hits.
- `grep -rn "require \"" lib/iso_terms/ | grep -v stdlib` returns
  zero hits (all gem requires hoisted).
- `Builder#build` <= 15 lines (currently ~13), `#merge_deliverable`
  <= 10 lines.
- Each new collaborator class has a focused spec.

## Files

- `lib/iso_terms.rb` (consolidate gem requires)
- `lib/iso_terms/builder.rb` (thin orchestrator)
- `lib/iso_terms/deliverable_scanner.rb` (new)
- `lib/iso_terms/concept_aggregator.rb` (new)
- `spec/iso_terms/deliverable_scanner_spec.rb` (new)
- `spec/iso_terms/concept_aggregator_spec.rb` (new)

## Depends on

- 03-external-cache-mode.md (Layout)
- 05-sts-ruby-direct-integration.md (TermReader removes Nokogiri fallback)
