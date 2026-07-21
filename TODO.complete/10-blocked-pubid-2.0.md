# 10 — Blocked: pubid 2.0 prerelease integration

## Status

**Blocked** on `relaton-nist` loosening its `pubid ~> 1.15.6`
constraint. Pubid 2.0 (~/src/pubid/pubid) has the API we want
(`Pubid::Iso.parse("ISO 19101-1:2014").to_urn`), but Bundler cannot
resolve 2.0 alongside `glossarist > relaton > relaton-nist > pubid ~> 1.x`.

## Workaround

The hand-rolled `IsoTerms::StandardKey` regex (now extended to handle
ISO, IEC, ISO/IEC, ISO/TS, ISO/TR, ISO/PAS, ISO/R, ISO/Guide, ISO/IWA)
covers every prefix shape in the iso-obp-data manifest. It's not a
replacement for pubid's full normalization pipeline but it's enough
for the dataset-build path.

## When to revisit

Once glossarist-ruby bumps its relaton-nist dep (or pubid 2.0 ships a
stable release and relaton-nist upgrades), drop the StandardKey regex
in favor of:

```ruby
identifier = Pubid.parse(source_ref)
prefix = identifier.publisher.to_s
```

The StandardKey external API (parse/to_s/file_safe) can stay; just
swap the implementation.

## Dependencies

- glossarist-ruby to bump relaton-nist dep, OR
- pubid 2.0 to release a stable version that relaton-nist accepts
