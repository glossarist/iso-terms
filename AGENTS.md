# AGENTS.md

Guidance for AI coding agents working in this repository.

## Project overview

`iso-terms` is a Ruby gem (currently v0.1.0, by Ribose, BSD-2-Clause) that
batch-extracts terminology from ISO standards published on the ISO Online
Browsing Platform (OBP) and produces a
[Glossarist](https://github.com/glossarist) dataset in grouped YAML format —
one `.yaml` file per concept, containing all language localizations.

It works for any ISO technical committee, any set of languages, or individual
documents. The default target is ISO/TC 211 (geographic information) in
English and French.

### Three-stage pipeline

Each stage is idempotent and safe to re-run:

```
ISO Open Data ──► catalog/  (metadata JSONL, ~50k deliverables)
                       │  filter by committee / references
                       ▼
                  cache/ISO-19101-1-2014/en.xml   ◄── persistent checkpoint
                  cache/ISO-19101-1-2014/fr.xml   ◄── skip if exists
                       │  always rebuilds from cache
                       ▼
                  dataset/*.yaml  (grouped YAML: 1 file, all languages)
```

| Stage   | Class               | Input          | Output     | Network |
|---------|---------------------|----------------|------------|---------|
| Catalog | `IsoTerms::Catalog` | ISO Open Data  | `catalog/` | ~1 min  |
| Fetch   | `IsoTerms::Fetcher` | `catalog/`     | `cache/`   | varies  |
| Build   | `IsoTerms::Builder` | `cache/`       | `dataset/` | none    |

- **Catalog** downloads the ISO Open Data deliverables metadata (single JSONL
  file from Azure blob storage) to `catalog/iso_deliverables_metadata.jsonl`.
  Filtering happens in memory after download; switching committees does not
  re-download. Only published base documents are kept: `currentStage` in
  `PUBLISHED_STAGES` (6060, 9020, 9060, 9092, 9093, 9599), no supplements
  (`supplementType` nil), and at least one language.
- **Fetch** downloads STS XML and the raw OBP preview HTML from the OBP for
  each selected deliverable and language, writing
  `cache/<reference>/<lang>.xml` and `cache/<reference>/<lang>.html`. The
  OBP assigns a per-deliverable version segment (`v1`, `v2`, ...) that is
  not knowable from metadata and `obp-access` hardcodes `v1`, so the
  Fetcher auto-discovers the correct version by probing `v1` through `v5`
  (`Fetcher::MAX_VERSION`). Already-cached files are never fetched again —
  the cache is the pipeline's checkpoint.
- **Build** reads cached STS XML, extracts terminology with the Glossarist
  STS importer (`Glossarist::Sts::TermExtractor` +
  `Glossarist::Sts::TermMapper`), and also extracts table-carried terms from
  cached HTML via `Obp::Access::TableTermExtractor` (ISO 80000 quantity
  tables). Localizations are merged across languages by concept ID, each ID
  is prefixed with the standard key, and one grouped YAML file per concept
  is written to `dataset/`. It deletes and recreates `dataset/` on every
  run (cache is untouched).

## Technology stack

- **Ruby** >= 3.0 (developed on 3.4). No `.ruby-version` file.
- **Bundler** for dependencies. `Gemfile.lock` is gitignored.
- Runtime dependencies (see `iso-terms.gemspec`):
  - `glossarist` ~> 2.8 — concept model and STS import
  - `obp-access` ~> 0.1.5 — ISO OBP content fetching (provides
    `Obp::Access::Deliverable`, `Obp::Access.fetch`, and
    `Obp::Access.from_html` for external HTML conversion)
  - `thor` ~> 1.3 — CLI framework
- Development dependencies: `rake` ~> 13.0, `rspec` ~> 3.13.
- **Important**: the `Gemfile` overrides `glossarist` with a local path:
  `gem "glossarist", path: "../glossarist-ruby"`, and `obp-access` with
  `gem "obp-access", path: "../../mn/obp-access"`. Sibling checkouts of both
  must exist for `bundle install` to work, or those lines must be
  adjusted/removed.
- No CI configuration (no `.github/`), no linter config (no RuboCop /
  Standard). Style is enforced by convention only.

## Repository layout

- `lib/iso_terms.rb` — entry point; requires stdlib (`json`, `fileutils`,
  `net/http`, `uri`) and sets up `autoload` for all `IsoTerms` classes.
- `lib/iso_terms/` — all implementation, one class per file:
  - `pipeline.rb` — `IsoTerms::Pipeline`, composition root. Owns the
    directory layout (`catalog/`, `cache/`, `dataset/` under `root_dir`),
    constructs the stage classes, exposes `run` / `refresh` / `fetch` /
    `build` / `status`.
  - `catalog.rb`, `fetcher.rb`, `builder.rb` — the three stages.
  - `cli.rb` — `IsoTerms::CLI < Thor`; commands `all`, `catalog`, `fetch`,
    `build`, `status`.
  - `selection.rb` — `IsoTerms::Selection` value object. Encapsulates the
    deliverable-selection priority rule (references > committee > default);
    the rest of the codebase accepts a `Selection` instance rather than
    re-encoding the rule.
  - `standard_key.rb` — `IsoTerms::StandardKey` value object. Parses an ISO
    reference (`"ISO 19101-1:2014"`, `"ISO/TS 19130-2:2014"`) into the
    canonical key (`"19101-1:2014"`, `"TS-19130-2:2014"`). Raises
    `StandardKey::ParseError` on unrecognized input.
  - `concept_id.rb` — `IsoTerms::ConceptId` value object. Pairs a
    `StandardKey` with a term label (`"3.1"`) to form the full concept ID
    (`"19101-1:2014:3.1"`); `file_safe` replaces colons with underscores
    for filenames.
  - `table_term_mapper.rb` — `IsoTerms::TableTermMapper` maps
    `Obp::Access::TableTermExtractor` entries (ISO 80000 quantity tables)
    to `Glossarist::ManagedConcept` localizations.
  - `version.rb` — `IsoTerms::VERSION`.
- `exe/iso-terms` — executable; requires `bundler/setup`, unshifts `lib`
  onto `$LOAD_PATH`, calls `IsoTerms::CLI.start(ARGV)`.
- `spec/` — RSpec suite (see Testing).
- `catalog/`, `cache/`, `dataset/` — generated data directories (gitignored,
  except `catalog/gaps.yaml`, which is committed documentation of
  deliverables that yield zero terms).
- `Rakefile` — pipeline tasks (see Build commands).
- `README.adoc` — full user documentation (AsciiDoc); keep it in sync with
  behavior changes. It documents the public Ruby API, CLI, selection modes,
  resumability, output format, and concept ID scheme.

## Build and run commands

Setup: `bundle install` (requires the sibling `../glossarist-ruby` checkout,
see above).

Rake (operates on the current working directory):

```bash
rake              # default: catalog → fetch → build
rake catalog      # download ISO Open Data metadata
rake fetch        # fetch STS XML from OBP (skips cached)
rake build        # build dataset from cache (fast, no network)
rake status       # show pipeline status
rake clean        # delete dataset/ (keeps cache)
rake reset        # delete cache/ + dataset/ (forces re-fetch)
rake clobber      # delete catalog/ + cache/ + dataset/
```

CLI (`bundle exec exe/iso-terms` or the installed `iso-terms`); all commands
accept `--tc`, `--languages`, `-d/--dir`, and positional `REFERENCES`:

```bash
iso-terms all                          # full pipeline (default: ISO/TC 211, en+fr)
iso-terms all --tc "ISO/TC 204"        # other committee
iso-terms status --tc all              # all committees (no filter)
iso-terms fetch "ISO 19115-1:2014"     # single document
iso-terms fetch --from-file documents.txt
iso-terms all --languages en,fr,ru
iso-terms help all                     # Thor convention: help before command
```

Ruby API entry point: `IsoTerms::Pipeline.new(root_dir:, committee:,
languages:, references:)` with `run` / `refresh(force:)` / `fetch` / `build`
/ `status`.

## Testing instructions

- Run the suite: `bundle exec rspec` (no `.rspec` file; defaults work).
- 66 examples, all passing as of this writing. The suite runs fully offline:
  no network access in tests.
- Layout: one spec per class under `spec/iso_terms/`
  (`catalog_spec.rb`, `fetcher_spec.rb`, `builder_spec.rb`,
  `pipeline_spec.rb`, `selection_spec.rb`, `standard_key_spec.rb`,
  `concept_id_spec.rb`); `spec/spec_helper.rb` is required via
  `require_relative "../spec_helper"`.
- Conventions:
  - Filesystem-touching tests use `Dir.mktmpdir` and clean up in
    `after { FileUtils.rm_rf(tmpdir) }`.
  - `spec/fixtures/sample_catalog.jsonl` provides catalog metadata;
    `sample_catalog_path` is a spec_helper helper.
  - Network is stubbed at the boundary: `allow(Obp::Access).to
    receive(:fetch)` with a double responding to `to_xml(pretty:)` and
    `html`.
  - Minimal inline STS XML heredocs are used for Builder/Pipeline tests.
  - RSpec config: `verify_partial_doubles = true`, `config.order = :random`.
- Add a spec for every behavior change, mirroring the one-spec-per-class
  layout.

## Code style guidelines

- Every Ruby file starts with `# frozen_string_literal: true`.
- 2-space indentation; double-quoted strings; `%w[...]` for word arrays.
- One class per file under `lib/iso_terms/`, registered via `autoload` in
  `lib/iso_terms.rb` (alphabetical order).
- Design: `Pipeline` is a thin composition root; domain rules live in value
  objects (`Selection`, `StandardKey`, `ConceptId`) with parse/format
  responsibilities and `to_s` / `file_safe` canonical forms. Follow this
  pattern instead of adding conditionals to the stage classes.
- Stages print progress to stdout with `puts`; errors in the Fetcher are
  rescued per-deliverable so one failure does not abort the batch. The CLI
  rescues and exits 1 with a red `Error:` message.
- Comments: concise class-level doc comments explaining responsibility and
  non-obvious domain rules (e.g. the OBP version-probing workaround).
  Light YARD-style `@param`/`@return` tags on public value-object methods.
- Make minimal, scoped changes; match surrounding conventions. Update
  `README.adoc` when user-visible behavior, the CLI, or the public API
  changes.

## Data, caching, and regenerating output

- `catalog/`, `cache/`, and `dataset/` are gitignored and regenerable via
  the pipeline. Never commit generated data; `catalog/gaps.yaml` is the one
  exception (hand-maintained documentation of zero-term deliverables).
- The cache directory is the pipeline's checkpoint: once an STS XML file
  lands on disk it is never fetched again. To re-fetch one deliverable,
  delete its directory under `cache/`; to re-fetch everything,
  `rake reset && rake fetch`.
- Concept IDs are prefixed with the standard key for global uniqueness:
  `ISO 19101-1:2014` term `3.1` → `19101-1:2014:3.1`, filename
  `19101-1_2014_3.1.yaml` (colons → underscores). Do not change this scheme
  casually — downstream consumers depend on it.
- Dataset snapshots are distributed as date-stamped zip archives
  (e.g. `20260618-isotc211-obp-terms.zip` at the repo root); `/dataset.zip`
  is gitignored.

## Security considerations

- The tool only reads public data sources (ISO Open Data on Azure blob
  storage, public OBP content). It uses no credentials, API keys, or
  secrets; there is nothing sensitive to leak from configuration.
- Network errors and missing OBP content are handled gracefully (per-
  deliverable rescue; version probing v1–v5); preserve this behavior so
  long batch runs are not aborted by single failures.
- Gem publishing requires MFA (`rubygems_mfa_required` in the gemspec).
- The gemspec packages only `lib/`, `exe/`, `README.adoc`, `LICENSE.txt`,
  the gemspec, and the `Rakefile` — generated data and specs are not
  shipped in the gem.

## Deployment / releasing

- Released as a Ruby gem from the gemspec (`spec.version` comes from
  `IsoTerms::VERSION` in `lib/iso_terms/version.rb`; bump it there).
  Homepage: <https://github.com/glossarist/iso-terms>.
- There is no CI pipeline in this repository; run `bundle exec rspec`
  locally before considering a change done.
