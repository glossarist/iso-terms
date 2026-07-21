# 11 — Stream dataset build (no in-memory accumulation)

## Why

The current `Builder#build` accumulates every concept from every
deliverable into a single in-memory `ManagedConceptCollection`, then
writes them all at the end. For the iso-obp-data bulk run (34,646
deliverables → ~1M+ concepts), this reaches 2.8GB RSS at the 30-minute
mark and keeps growing. Will OOM before completion.

The user's directive: use glossarist to write files in YAML STREAM
format — one document at a time, not all in memory.

## Scope

- Refactor `Builder#build` to stream: iterate deliverables one by
  one, materialise each concept as YAML, write directly to its
  `<file_safe>.yaml` file in the dataset dir.
- Cross-deliverable merge (same concept ID in multiple deliverables)
  becomes a no-op: if the target file already exists, the new
  localizations are appended via Glossarist's YAML stream loader.
  This is rare enough that the O(N) load-merge-write per occurrence
  is acceptable.
- Drop `save_grouped_concepts_to_files` in favour of per-concept
  `ManagedConcept#to_yaml` writes.
- New collaborator `IsoTerms::DatasetWriter` owns the streaming
  write logic (MECE separation from Builder).

## Acceptance

- Memory stays bounded (~200MB) regardless of dataset size.
- `bundle exec exe/iso-terms build-from-external` completes on the
  full iso-obp-data cache without OOM.
- Output files identical (modulo write order) to the accumulator
  version on a small subset.
- Spec coverage for DatasetWriter.

## Files

- `lib/iso_terms/dataset_writer.rb` (new)
- `lib/iso_terms.rb` (autoload)
- `lib/iso_terms/builder.rb` (use DatasetWriter)
- `spec/iso_terms/dataset_writer_spec.rb` (new)

## Depends on

(none — standalone refactor)
