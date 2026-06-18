# frozen_string_literal: true

require "thor"

module IsoTerms
  class CLI < Thor
    def self.common_options
      option :dir, aliases: "-d", type: :string, default: ".",
                   desc: "Working directory"
      option :tc, type: :string, default: Selection::DEFAULT_COMMITTEE,
                  desc: "Technical committee (e.g. 'ISO/TC 204'). Use 'all' for no filter."
      option :languages, type: :string, default: Fetcher::DEFAULT_LANGUAGES.join(","),
                         desc: "Comma-separated language codes (e.g. 'en,fr,ru')"
    end

    desc "all [REFERENCES...]", "Run the full pipeline (catalog → fetch → build)"
    common_options
    option :force_catalog, type: :boolean, default: false, desc: "Force re-download catalog"
    option :from_file, type: :string, desc: "File with one reference per line"
    def all(*references)
      pipeline = make_pipeline(options, references)
      pipeline.refresh(force: options[:force_catalog])
      pipeline.fetch
      pipeline.build
    rescue StandardError => e
      say "Error: #{e.message}", :red
      exit 1
    end

    desc "catalog", "Download ISO Open Data catalog metadata"
    common_options
    option :force, type: :boolean, default: false, desc: "Force re-download"
    def catalog
      pipeline = make_pipeline(options, [])
      pipeline.refresh(force: options[:force])
      say "Catalog ready.", :green
    rescue StandardError => e
      say "Error: #{e.message}", :red
      exit 1
    end

    desc "fetch [REFERENCES...]", "Fetch STS XML from ISO OBP (skips already cached)"
    common_options
    option :from_file, type: :string, desc: "File with one reference per line"
    def fetch(*references)
      pipeline = make_pipeline(options, references)
      pipeline.refresh
      pipeline.fetch
    rescue StandardError => e
      say "Error: #{e.message}", :red
      exit 1
    end

    desc "build", "Build Glossarist dataset from cached STS XML"
    common_options
    def build
      pipeline = make_pipeline(options, [])
      pipeline.build
    rescue StandardError => e
      say "Error: #{e.message}", :red
      exit 1
    end

    desc "status", "Show pipeline status"
    common_options
    def status
      pipeline = make_pipeline(options, [])
      pipeline.status
    end

    def self.exit_on_failure?
      true
    end

    private

    def make_pipeline(options, references)
      refs = resolve_references(references, options[:from_file])
      IsoTerms::Pipeline.new(
        root_dir: options[:dir],
        committee: parse_committee(options[:tc]),
        languages: parse_languages(options[:languages]),
        references: refs
      )
    end

    def resolve_references(references, from_file)
      refs = references.empty? ? nil : references
      return refs if refs || from_file.nil?

      File.readlines(from_file).map(&:strip).reject(&:empty?)
    end

    def parse_committee(raw)
      return nil if raw.nil? || raw.downcase == "all"
      raw
    end

    def parse_languages(raw)
      return Fetcher::DEFAULT_LANGUAGES if raw.nil? || raw.empty?

      raw.split(",").map(&:strip).map(&:downcase).reject(&:empty?)
    end
  end
end
