# frozen_string_literal: true

source "https://rubygems.org"

gemspec

# Local development override (adjust path as needed)
gem "glossarist", path: "../glossarist-ruby"

# Local obp-access checkout (0.1.5: external HTML conversion + table terms)
gem "obp-access", path: "../../mn/obp-access"

# Local sts-ruby checkout (NISO STS / ISOSTS reading). sts is already
# a transitive dep via glossarist; this just pins the local checkout
# for in-tree iteration.
gem "sts", path: "../../mn/sts-ruby"
