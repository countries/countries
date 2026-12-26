# frozen_string_literal: true

module ISO3166
  # Handles building the in memory store of countries data
  class Data
    extend SubdivisionMethods
    extend LocalesMethods
    extend SnapshotMethods
    extend RegistrationMethods

    @main_state = SnapshotMethods::State.build(nil)
    CACHE_DIR = ISO3166.shareable([File.dirname(__FILE__), 'cache'])

    def initialize(alpha2)
      alpha2 = alpha2.to_s if alpha2.is_a?(Symbol)
      alpha2 = alpha2.upcase if alpha2.match?(/[a-z]/)

      @alpha2 = alpha2
    end

    def call
      self.class.update_cache[@alpha2]
    end

    class << self
      # Registers a new Country with custom data.
      # If you are overriding an existing country, this does not perform a deep merge so you will need to __bring in all data you wish to be available__.
      # Overriding an existing country will also remove it from the internal management of translations.
      def register(data)
        state = writable_state('register')
        state.registered_data[data[:alpha2].upcase] = registered_entry(data)
        state.cache = cache.merge(state.registered_data)
      end

      # Removes a country from the loaded data
      def unregister(alpha2)
        alpha2 = alpha2.to_s.upcase
        state = writable_state('unregister')
        state.cache.delete(alpha2)
        state.registered_data.delete(alpha2)
      end

      def cache
        update_cache
      end

      # Resets the loaded data and cache
      def reset
        state = writable_state('reset')
        synchronized do
          state.cache = {}
          state.subdivisions = {}
          state.registered_data = {}
          ISO3166.configuration.loaded_locales = []
          ISO3166::Country.reset_country_cache
        end
      end

      def codes
        load_data!(st).keys
      end

      def update_cache
        state = st
        load_data!(state)
        sync_translations!(state.config)
        state.cache
      end

      def loaded_codes
        load_data!(st)
        st.loaded_country_codes
      end

      def datafile_path(file_array)
        File.join(*(CACHE_DIR + file_array))
      end

      private

      def load_data!(state)
        return state.cache unless load_required?(state)

        state.mutex.synchronize do
          state.cache = load_cache %w[countries.json]
          state.loaded_country_codes = state.cache.keys
          state.cache = state.cache.merge(state.registered_data)
        end
      end

      def sync_translations!(config)
        return unless cache_flush_required?(config)

        locales_to_remove(config).each do |locale|
          unload_translations(locale)
        end

        locales_to_load(config).each do |locale|
          load_translations(locale)
        end
      end

      def synchronized(&)
        st.mutex.synchronize(&)
      end

      def load_required?(state)
        state.mutex.synchronize { state.cache.empty? }
      end

      # Codes that we have translations for in dataset
      def internal_codes
        st.loaded_country_codes - st.registered_data.keys
      end

      def cache_flush_required?(config)
        !locales_to_load(config).empty? || !locales_to_remove(config).empty?
      end

      def load_translations(locale)
        synchronized do
          locale_names = load_cache(['locales', "#{locale}.json"])
          internal_codes.each do |alpha2|
            load_alpha2_translation_for_locale(alpha2, locale, locale_names)
          end
          ISO3166.configuration.loaded_locales << locale
        end
      end

      def load_alpha2_translation_for_locale(alpha2, locale, locale_names)
        country = st.cache[alpha2]
        country['translations'] ||= Translations.new
        country['translations'][locale] = locale_names[alpha2].freeze
        country['translated_names'] = country['translations'].values.freeze
      end

      def unload_translations(locale)
        synchronized do
          internal_codes.each do |alpha2|
            unload_alpha2_translation_for_locale(alpha2, locale)
          end
          ISO3166.configuration.loaded_locales.delete(locale)
        end
      end

      def unload_alpha2_translation_for_locale(alpha2, locale)
        country = st.cache[alpha2]
        country['translations'].delete(locale)
        country['translated_names'] = country['translations'].values.freeze
      end

      def load_cache(file_array)
        file_path = datafile_path(file_array)
        File.exist?(file_path) ? JSON.parse(File.binread(file_path)) : {}
      end

      def subdivision_file_path(alpha2)
        File.join(File.dirname(__FILE__), 'data', 'subdivisions', "#{alpha2}.yaml")
      end
    end
  end
end
