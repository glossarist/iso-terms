# frozen_string_literal: true

require "glossarist"

module IsoTerms
  # Maps one Obp::Access::TableTermExtractor entry hash to a
  # Glossarist::ManagedConcept with a single localization.
  #
  # Entry shape (see obp-access TableTermExtractor):
  #   {
  #     "id" => "12-1.1",
  #     "designation" => "lattice vector",
  #     "definition" => "...",
  #     "symbol" => "R",
  #     "unit" => "m",
  #     "remarks" => "...",
  #     "source" => { "table" => "tab_1", "section" => "3" },
  #   }
  class TableTermMapper
    def map(entry, language_code, source_ref)
      concept = Glossarist::ManagedConcept.new(data: { id: entry["id"] })
      concept.add_localization(
        build_localized_concept(entry, language_code, source_ref),
      )
      concept
    end

    private

    def build_localized_concept(entry, language_code, source_ref)
      Glossarist::LocalizedConcept.of_yaml(
        "data" => {
          "language_code" => Glossarist::Sts.convert_language_code(language_code),
          "terms" => build_terms(entry),
          "definition" => build_definitions(entry["definition"]),
          "notes" => build_notes(entry),
          "sources" => build_sources(entry, source_ref),
          "entry_status" => "valid",
        }.compact,
      )
    end

    def build_terms(entry)
      terms = [
        {
          "type" => "expression",
          "designation" => entry["designation"],
          "normative_status" => "preferred",
        },
      ]
      if entry["symbol"]
        terms << {
          "type" => "symbol",
          "designation" => entry["symbol"],
          "normative_status" => "preferred",
        }
      end
      terms
    end

    def build_definitions(text)
      return [] unless text && !text.empty?

      [{ "content" => text }]
    end

    def build_notes(entry)
      notes = []
      if entry["unit"] && !entry["unit"].empty?
        notes << { "content" => "Unit: #{entry['unit']}" }
      end
      if entry["remarks"] && !entry["remarks"].empty?
        notes << { "content" => entry["remarks"] }
      end
      notes
    end

    def build_sources(entry, source_ref)
      sources = []
      return sources unless source_ref

      origin = { "ref" => SourceRef.new(source_ref).to_h }
      section = entry.dig("source", "section")
      origin["clause"] = section if section

      sources << {
        "status" => "identical",
        "type" => "authoritative",
        "origin" => origin,
      }
      sources
    end
  end
end
