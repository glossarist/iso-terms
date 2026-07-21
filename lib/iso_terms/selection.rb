# frozen_string_literal: true

module IsoTerms
  # Encapsulates the deliverable-selection rule: references take precedence
  # over committee, which takes precedence over the default committee.
  #
  # Removes the need for callers (Pipeline, Catalog) to each encode the
  # precedence rule. Construct once, pass around, ask it to filter.
  #
  # Modes (priority order):
  #   1. :by_references — exact match against a normalized reference list
  #   2. :by_committee  — filter by owner committee
  #   3. :all           — no filter
  class Selection
    # Legacy committee default. Callers should pass +committee: nil+
    # explicitly to opt into the all-committees mode; this constant is
    # kept only so downstream code that references it does not break.
    DEFAULT_COMMITTEE = "ISO/TC 211"

    attr_reader :references, :committee

    # @param references [Array<String>, nil] if non-nil, committee is ignored
    # @param committee [String, nil] e.g. "ISO/TC 211"; pass +nil+ (default)
    #   to select across all committees
    def initialize(references: nil, committee: nil)
      @references = references&.map { |r| normalize_ref(r) }
      # References take precedence: committee is irrelevant when references given.
      @committee = @references.nil? ? committee : nil
    end

    def mode
      return :by_references if @references
      return :by_committee if @committee

      :all
    end

    # @param deliverables [Enumerable<Obp::Access::Deliverable>]
    # @return [Array<Obp::Access::Deliverable>]
    def apply_to(deliverables)
      case mode
      when :by_references
        deliverables.select { |d| @references.include?(normalize_ref(d.reference)) }
      when :by_committee
        deliverables.select { |d| d.owner_committee == @committee }
      else
        deliverables.to_a
      end
    end

    # Human-readable description of the active mode, for status output.
    def describe_mode
      case mode
      when :by_references then "matching #{@references.size} reference(s)"
      when :by_committee  then "from #{@committee}"
      else                     "from all committees"
      end
    end

    private

    def normalize_ref(ref)
      ref.to_s.upcase.gsub(/\s+/, " ").strip
    end
  end
end
