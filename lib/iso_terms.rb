# frozen_string_literal: true

require "json"
require "fileutils"
require "net/http"
require "uri"

module IsoTerms
  VERSION = "0.1.0"

  autoload :Builder,  "#{__dir__}/iso_terms/builder"
  autoload :CLI,      "#{__dir__}/iso_terms/cli"
  autoload :Catalog,  "#{__dir__}/iso_terms/catalog"
  autoload :Fetcher,  "#{__dir__}/iso_terms/fetcher"
  autoload :Pipeline, "#{__dir__}/iso_terms/pipeline"
end
