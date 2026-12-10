# frozen_string_literal: true

module ISO3166
  # Per-Ractor data and the opt-in shareable snapshot, mixed into ISO3166::Data.
  module SnapshotMethods
    # Data held for the current Ractor. +shared+ is true once it was built from the make_shareable! snapshot.
    State = Struct.new(:cache, :loaded_country_codes, :registered_data, :mutex, :subdivisions, :shared,
                       :configuration) do
      def self.build(snapshot)
        return new({}, [], {}, Mutex.new, {}, false) unless snapshot

        new(snapshot[:cache], snapshot[:loaded_country_codes], snapshot[:registered_data], Mutex.new, {}, true)
      end

      def config
        self.configuration ||= Configuration.new
      end
    end

    # The data of the current Ractor. Hot paths call it once and pass the State down.
    if RACTOR_AWARE
      def st
        Ractor.main? ? @main_state : ISO3166.ractor_local(:iso3166_data) { State.build(@snapshot) }
      end
    else
      def st
        @main_state
      end
    end

    # Loads the countries and the configured locales, then makes them shareable so non-main Ractors read them
    # instead of loading their own copy. Call it from the main Ractor once register and locales are final.
    # Afterwards register, unregister, reset and changing locales raise FrozenError.
    def make_shareable!
      raise 'make_shareable! requires Ruby 3.4 or newer' unless RACTOR_AWARE
      raise 'make_shareable! must be called from the main Ractor' unless ISO3166.main_ractor?

      update_cache
      return if shared?

      synchronized { publish_snapshot(st) }
    end

    def publish_snapshot(state)
      config = state.config
      snapshot = ISO3166.shareable({ cache: state.cache, loaded_country_codes: state.loaded_country_codes,
                                     registered_data: state.registered_data, locales: config.locales,
                                     loaded_locales: config.loaded_locales }, copy: true)
      state.cache = snapshot[:cache]
      state.loaded_country_codes = snapshot[:loaded_country_codes]
      state.registered_data = snapshot[:registered_data]
      @snapshot = snapshot
      state.shared = true
    end

    def shared?
      st.shared
    end

    def snapshot_locales
      @snapshot&.fetch(:locales) if shared?
    end

    def snapshot_loaded_locales
      @snapshot&.fetch(:loaded_locales) if shared?
    end

    def ensure_mutable!(action)
      raise FrozenError, "ISO3166 data was made Ractor shareable, #{action} is no longer possible" if shared?
    end

    def writable_state(action)
      ensure_mutable!(action)
      st
    end
  end
end
