module GroqRuby
  module Resources
    # Namespace for the three audio sub-resources: speech, transcriptions,
    # and translations.
    class Audio
      def initialize(transport)
        @transport = transport
      end

      # @return [Audio::Speech]
      def speech
        @speech ||= Audio::Speech.new(@transport)
      end

      # @return [Audio::Transcriptions]
      def transcriptions
        @transcriptions ||= Audio::Transcriptions.new(@transport)
      end

      # @return [Audio::Translations]
      def translations
        @translations ||= Audio::Translations.new(@transport)
      end
    end
  end
end
