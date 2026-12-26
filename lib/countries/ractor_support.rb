# frozen_string_literal: true

module ISO3166
  # Per-Ractor storage needs Ruby 3.4 (Ractor.store_if_absent). Older Rubies keep a single process wide copy.
  RACTOR_AWARE = Object.const_defined?(:Ractor) && Ractor.respond_to?(:store_if_absent)

  # Caches kept for each class extended with the country class and finder methods.
  ClassLocal = Struct.new(:instance_cache, :parsed_values, :searchable_attributes)

  if RACTOR_AWARE
    def self.main_ractor?
      Ractor.main?
    end
  else
    def self.main_ractor?
      true
    end
  end

  # Value stored under +key+ for the current non-main Ractor, built with the block on first use.
  # The main Ractor keeps its state in module and class instance variables, as before.
  def self.ractor_local(key, &)
    Ractor.store_if_absent(key, &)
  end

  # Caches of +owner+ in the current non-main Ractor, kept apart so subclasses (e.g. the global ::Country) have their own.
  def self.class_local(owner)
    ractor_local(:iso3166_class_local) { {}.compare_by_identity }[owner] ||= ClassLocal.new({}, {}, nil)
  end

  # Deep-freezes +object+ so non-main Ractors can read it.
  def self.shareable(object, copy: false)
    RACTOR_AWARE ? Ractor.make_shareable(object, copy: copy) : object.freeze
  end
end
