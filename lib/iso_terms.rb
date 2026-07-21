# frozen_string_literal: true

require "json"
require "fileutils"
require "net/http"
require "uri"

module IsoTerms
  autoload :Builder,         "#{__dir__}/iso_terms/builder"
  autoload :CLI,             "#{__dir__}/iso_terms/cli"
  autoload :Catalog,         "#{__dir__}/iso_terms/catalog"
  autoload :ConceptId,       "#{__dir__}/iso_terms/concept_id"
  autoload :Fetcher,         "#{__dir__}/iso_terms/fetcher"
  autoload :Pipeline,        "#{__dir__}/iso_terms/pipeline"
  autoload :Selection,       "#{__dir__}/iso_terms/selection"
  autoload :StandardKey,     "#{__dir__}/iso_terms/standard_key"
  autoload :TableTermMapper, "#{__dir__}/iso_terms/table_term_mapper"
  autoload :VERSION,         "#{__dir__}/iso_terms/version"
end
