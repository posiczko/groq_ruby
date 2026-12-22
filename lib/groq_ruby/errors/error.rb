module GroqRuby
  # Base for every error raised by this gem. Callers can rescue this single
  # class and degrade gracefully without enumerating subclasses.
  class Error < StandardError
  end
end
