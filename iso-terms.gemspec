# frozen_string_literal: true

require_relative "lib/iso_terms/version"

Gem::Specification.new do |spec|
  spec.name          = "iso-terms"
  spec.version       = IsoTerms::VERSION
  spec.authors       = ["Ribose"]
  spec.email         = ["open.source@ribose.com"]

  spec.summary       = "Batch-extract ISO terminology into Glossarist datasets."
  spec.description   = <<~DESC
    Fetches STS XML from the ISO Online Browsing Platform (OBP) and extracts
    terminology into Glossarist grouped YAML format. Works for any ISO
    technical committee, any set of languages, or individual documents.
  DESC
  spec.homepage      = "https://github.com/glossarist/iso-terms"
  spec.license       = "BSD-2-Clause"
  spec.required_ruby_version = Gem::Requirement.new(">= 3.0.0")

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["bug_tracker_uri"] = "#{spec.homepage}/issues"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.glob("{lib,exe}/**/*").reject { |f| File.directory?(f) } +
               %w[README.adoc LICENSE.txt iso-terms.gemspec Rakefile]
  spec.bindir        = "exe"
  spec.executables   = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "glossarist", "~> 2.8"
  spec.add_dependency "obp-access", "~> 0.1.4"
  spec.add_dependency "thor", "~> 1.3"

  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.13"
end
