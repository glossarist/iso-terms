# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe IsoTerms::DatasetIdentity do
  describe "defaults" do
    subject(:identity) { described_class.new(version: "0.2.0", languages: %w[eng fra]) }

    it "uses the iso-terms URN" do
      expect(identity.urn).to eq("urn:iso:std:iso:terms")
    end

    it "uses the default human name" do
      expect(identity.name).to eq("ISO terminology (Glossarist dataset)")
    end

    it "uses ISO as the publisher" do
      expect(identity.publisher).to eq("ISO")
    end

    it "is frozen" do
      expect(identity).to be_frozen
    end
  end

  describe "serialization" do
    it "produces the concept-model register.yaml shape" do
      identity = described_class.new(
        urn: "urn:iso:std:iso:14812",
        name: "Geolexica",
        publisher: "ISO/TC 204",
        version: "1.0.0",
        languages: %w[eng fra],
      )
      expect(identity.to_h).to eq(
        "urn" => "urn:iso:std:iso:14812",
        "name" => "Geolexica",
        "publisher" => "ISO/TC 204",
        "version" => "1.0.0",
        "languages" => %w[eng fra],
      )
    end
  end

  describe "value semantics" do
    it "implements == and eql? by value" do
      a = described_class.new(version: "1", languages: %w[eng])
      b = described_class.new(version: "1", languages: %w[eng])
      expect(a).to eq(b)
      expect(a.hash).to eq(b.hash)
    end
  end
end
