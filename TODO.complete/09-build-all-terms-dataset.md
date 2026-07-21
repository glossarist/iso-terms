# 09 — Build all-terms Glossarist dataset from iso-obp-data

## Why

End-goal: a Glossarist dataset of every extractable ISO term, built
from the bulk-scraped `iso-obp-data` cache. Uses sts-ruby directly,
applies concept-model attribution, includes a `register.yaml`.

## Scope

- After TODOs 02–08 are complete, run:
  ```sh
  bundle exec exe/iso-terms build-from-external \
    --html ../mn/iso-obp-data/html \
    --xml  ../mn/iso-obp-data/xml \
    --out  dataset-all \
    --urn  urn:iso:std:iso:terms \
    --name "ISO terminology (Glossarist dataset)"
  ```
- Verify the dataset:
  - Every deliverable directory in iso-obp-data with at least one
    `.xml` produces concepts.
  - Concept IDs are standard-key prefixed.
  - Sources match the concept-model shape.
  - `register.yaml` declares the URN.
  - No concept has a nil designation or definition (data-quality
    spec).
- Commit a date-stamped snapshot zip to the iso-terms repo root
  (matches existing snapshot convention).

## Acceptance

- `dataset-all/` exists with `register.yaml` + grouped YAML files.
- Concept count is non-zero and matches the iso-obp-data dir count
  (modulo deliverables with no terminology sections).
- `dataset-all-$(date +%Y%m%d).zip` exists.
- A "what's in this dataset" README in `dataset-all/OVERVIEW.md`
  summarises counts per committee, language, and designation type.

## Files

- `dataset-all/` (generated — gitignored)
- `dataset-all/OVERVIEW.md` (committed; tracks dataset shape)
- `Rakefile` (new `bundle exec rake build:all` task)
- `README.adoc` (link to OVERVIEW)

## Depends on

- 02-all-committees-default.md
- 03-external-cache-mode.md
- 04-concept-model-attribution.md
- 05-sts-ruby-direct-integration.md
- 06-dataset-register-yaml.md
