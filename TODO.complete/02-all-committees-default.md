# 02 — Drop TC 211 default; support building every committee

## Why

Pipeline and CLI default to `Selection::DEFAULT_COMMITTEE` (`"ISO/TC 211"`).
For an "all ISO terms" dataset we need to build across every committee
without filtering. Currently `--tc all` already does this, but it's an
opt-in flag rather than a first-class mode. The Pipeline should accept
a `committee: nil` ("everything") and surface it cleanly through the
CLI default.

## Scope

- `IsoTerms::Selection::DEFAULT_COMMITTEE` is removed; callers must
  pass `committee:` explicitly (or `nil` for everything).
- `Pipeline.new(root_dir:, languages:, references:, committee: nil)`
  — default is "all committees".
- `IsoTerms::CLI` `--tc` default is `nil` (i.e. all committees). The
  `tc all` escape hatch stays for explicitness.
- `IsoTerms::Catalog` no longer special-cases `nil` committee — it
  just skips the committee filter step.
- README updated to reflect the new default.

## Acceptance

- `iso-terms build` (no flags) builds from every cached deliverable
  regardless of committee.
- `iso-terms build --tc "ISO/TC 211"` still filters to TC 211.
- `spec/iso_terms/selection_spec.rb` updated; pipeline_spec and
  catalog_spec cover the no-committee case.

## Files

- `lib/iso_terms/selection.rb`
- `lib/iso_terms/pipeline.rb`
- `lib/iso_terms/cli.rb`
- `lib/iso_terms/catalog.rb`
- `spec/iso_terms/selection_spec.rb`
- `spec/iso_terms/pipeline_spec.rb`
- `spec/iso_terms/catalog_spec.rb`
- `README.adoc`

## Depends on

(none)
