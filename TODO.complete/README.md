# Index — TODO.complete/

Execution order matters; later TODOs build on earlier ones.

| # | Title | Repo | Status |
|---|-------|------|--------|
| 01 | Refactor scraper to lib/ with autoload | iso-obp-data | pending |
| 02 | Drop TC 211 default; all-committees mode | iso-terms | pending |
| 03 | Build dataset from external cache (iso-obp-data) | iso-terms | pending |
| 04 | Concept-model attribution (ConceptSource shape) | iso-terms | pending |
| 05 | sts-ruby direct integration in Builder | iso-terms | pending |
| 06 | Dataset register.yaml + URN | iso-terms | pending |
| 07 | Specs coverage for new code paths | iso-terms | pending |
| 08 | Architectural cleanup: autoload + DRY + MECE | iso-terms | pending |
| 09 | Build all-terms Glossarist dataset from iso-obp-data | iso-terms | pending |

## Dependency graph

```
01  ── (iso-obp-data, independent)

02  ─── 03  ──┐
              ├── 09
04  ─── 05  ──┤
         │    │
06  ─────┴────┤
              │
07  ←─ 04, 05, 06
08  ←─ 03, 05
```

## Conventions

- **No `require_relative` in lib/.** Use autoload defined in the
  parent namespace file.
- **No `send` to private methods, no `instance_variable_get/set`, no
  `respond_to?` for type checks.** Use public API or `is_a?`.
- **No `double()` in specs.** Use real instances or lightweight
  `Struct` stubs at the boundary.
- **`# frozen_string_literal: true`** at the top of every Ruby file.
- **One class per file**, name-to-file convention (`IsoTerms::SourceRef`
  → `lib/iso_terms/source_ref.rb`).
- **Open/closed:** adding a new behaviour = adding a new class, not
  editing a switch.
- **DRY but not prematurely:** three similar lines is better than a
  wrong abstraction.
