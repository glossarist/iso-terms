# frozen_string_literal: true

source "https://rubygems.org"

gemspec

# Local development override (adjust path as needed)
gem "glossarist", path: "../glossarist-ruby"

# Force relaton 3.0 prerelease so pubid 2.0 prerelease resolves cleanly.
# Glossarist pins relaton < 3; we override here for in-tree iteration
# against the latest pubid 2.0 prerelease (~/src/pubid/pubid).
gem "relaton", ">= 3.0.0.pre.alpha.1", "< 4"

# Local pubid 2.0 prerelease (publication identifier parsing).
gem "pubid", path: "../../pubid/pubid"

# Local obp-access checkout (0.1.5: external HTML conversion + table terms)
gem "obp-access", path: "../../mn/obp-access"

# Local sts-ruby checkout (NISO STS / ISOSTS reading). sts is already
# a transitive dep via glossarist; this just pins the local checkout
# for in-tree iteration.
gem "sts", path: "../../mn/sts-ruby"
