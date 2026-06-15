# frozen_string_literal: true

require "json"
require "fileutils"
require "net/http"
require "uri"

require_relative "iso_terms/version"

module IsoTerms
  autoload :Builder,  "#{__dir__}/iso_terms/builder"
  autoload :CLI,      "#{__dir__}/iso_terms/cli"
  autoload :Catalog,  "#{__dir__}/iso_terms/catalog"
  autoload :Fetcher,  "#{__dir__}/iso_terms/fetcher"
  autoload :Pipeline, "#{__dir__}/iso_terms/pipeline"
end
