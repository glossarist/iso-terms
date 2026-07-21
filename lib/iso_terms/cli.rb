# frozen_string_literal: true

require "thor"

module IsoTerms
  class CLI < Thor
    def self.common_options
      option :dir, aliases: "-d", type: :string, default: ".",
                   desc: "Working directory"
      option :tc, type: :string, default: nil,
                  desc: "Technical committee (e.g. 'ISO/TC 204'). Default: all committees."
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

    desc "build-from-external", "Build a Glossarist dataset from an external scrape-output directory"
    option :html, type: :string, required: true,
                  desc: "Path to the external html/ root (e.g. ../mn/iso-obp-data/html)"
    option :xml, type: :string, required: true,
                 desc: "Path to the external xml/ root (e.g. ../mn/iso-obp-data/xml)"
    option :out, type: :string, default: "dataset",
                 desc: "Destination directory for the dataset"
    option :urn, type: :string, default: IsoTerms::DatasetIdentity::DEFAULT_URN,
                 desc: "Dataset URN written to register.yaml"
    option :name, type: :string, default: IsoTerms::DatasetIdentity::DEFAULT_NAME,
                  desc: "Human-readable dataset name"
    option :languages, type: :string, default: Fetcher::DEFAULT_LANGUAGES.join(","),
                       desc: "Comma-separated ISO 639-1 language codes (e.g. 'en,fr,ru')"
    def build_from_external
      languages = parse_languages(options[:languages])
      identity = IsoTerms::DatasetIdentity.new(
        urn: options[:urn],
        name: options[:name],
        version: IsoTerms::VERSION,
        languages: languages.map { |l| Glossarist::Sts.convert_language_code(l) },
      )
      IsoTerms::Pipeline.build_from_external(
        html_dir: options[:html],
        xml_dir: options[:xml],
        out_dir: options[:out],
        identity: identity,
        languages: languages,
      )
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
