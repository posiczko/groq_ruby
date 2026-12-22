module GroqRuby
  module Models
    # Tiny mixin that gives a Data subclass a `from_hash` constructor.
    # Walks the Data class's `members` and pulls each key out of the
    # incoming Hash (string-keyed). Unknown keys are ignored; missing keys
    # default to `nil`. Per-attribute coercions are declared on the class:
    #
    #   class MyModel < Data.define(:choices)
    #     extend ModelFactory
    #     coerce :choices, with: ->(arr) { arr.map { |h| Choice.from_hash(h) } }
    #   end
    module ModelFactory
      def coerce(attr, with:)
        coercions[attr] = with
      end

      def coercions
        @coercions ||= {}
      end

      def from_hash(hash)
        return nil if hash.nil?
        attrs = members.each_with_object({}) do |name, acc|
          raw = hash[name.to_s] || hash[name]
          acc[name] = coercions.key?(name) ? coercions[name].call(raw) : raw
        end

        new(**attrs)
      end
    end
  end
end
