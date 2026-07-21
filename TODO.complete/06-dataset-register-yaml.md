# 06 — Dataset register.yaml + URN

## Why

The [concept-model](https://github.com/glossarist/concept-model) requires
each dataset to declare a URN in `register.yaml` so cross-dataset
relationship edges (`supersedes`, `see`, etc.) can reference concepts
in this dataset from outside. The current iso-terms Pipeline writes
concept YAML files directly into `dataset/` without a register.

## Scope

- New value object `IsoTerms::DatasetIdentity`:
  - holds `urn`, `name`, `publisher`, `version`, `languages`.
  - serializes to `register.yaml` shape per concept-model spec.
- Pipeline writes `register.yaml` at the dataset root alongside the
  concept YAMLs.
- Default identity for the iso-terms all-ISO dataset:
  ```yaml
  urn: urn:iso:std:iso:terms
  name: ISO terminology (Glossarist dataset)
  publisher: ISO
  version: <iso-terms gem version>
  languages: [eng, fra]
  ```
- CLI exposes `--urn`, `--name`, `--version` overrides for downstream
  tools (e.g. TC 204 Geolexica uses a different URN).

## Acceptance

- `dataset/register.yaml` exists after `rake build` and validates
  against the concept-model schema.
- A `supersedes` edge from a concept in another dataset can reference
  an iso-terms concept by `urn:iso:std:iso:terms + id`.
- Specs for `DatasetIdentity` and a pipeline spec asserting the file
  is written.

## Files

- `lib/iso_terms/dataset_identity.rb` (new — value object)
- `lib/iso_terms.rb` (autoload)
- `lib/iso_terms/pipeline.rb` (write register.yaml during build)
- `lib/iso_terms/builder.rb` (hand identity through)
- `lib/iso_terms/cli.rb` (URN/name/version options)
- `spec/iso_terms/dataset_identity_spec.rb` (new)
- `spec/iso_terms/pipeline_spec.rb` (register.yaml assertion)
- `README.adoc`

## Depends on

(none)
