# frozen_string_literal: true

require "tmpdir"
require "iso_terms"

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.order = :random
end

def fixtures_path
  File.expand_path("fixtures", __dir__)
end

def sample_catalog_path
  File.join(fixtures_path, "sample_catalog.jsonl")
end
