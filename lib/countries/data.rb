# frozen_string_literal: true

module ISO3166
  # Handles building the in memory store of countries data
  class Data
    extend SubdivisionMethods
    extend LocalesMethods

    @cache_dir = [File.dirname(__FILE__), 'cache']
    @cache = {}
    @loaded_country_codes = []
    @registered_data = {}
    @mutex = Mutex.new
    @subdivisions = {}
    @translations_cache = {}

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
        alpha2 = data[:alpha2].upcase
        country_data = deep_stringify_keys(data.except('translations', :translations))
        translations = (data['translations'] || data[:translations] || {}).transform_keys(&:to_sym)
        country_data['translations'] = Translations.new.merge(translations)

        synchronized do
          @registered_data[alpha2] = country_data
          # An empty cache is left empty, so that loading it still brings in the built-in countries
          @cache = @cache.merge(@registered_data) unless @cache.empty?
        end
        cache
      end

      # Removes a country from the loaded data
      def unregister(alpha2)
        alpha2 = alpha2.to_s.upcase
        synchronized do
          # Replaced rather than changed in place, as other threads may be reading them
          @cache = @cache.except(alpha2)
          @loaded_country_codes -= [alpha2]
          @registered_data.delete(alpha2)
        end
      end

      def cache
        update_cache
      end

      # Resets the loaded data and cache
      def reset
        synchronized do
          @cache = {}
          @subdivisions = {}
          @registered_data = {}
          @translations_cache = {}
          ISO3166.configuration.loaded_locales = []
        end
      end

      def codes
        load_data!
        cached_codes
      end

      # Like +codes.include?+, without building the array or syncing the locales
      def code?(alpha2)
        load_data!.key?(alpha2)
      end

      def update_cache
        load_data!
        sync_translations!
        @cache
      end

      def loaded_codes
        load_data!
        @loaded_country_codes
      end

      # Country names in a locale, keyed by alpha2, with the registered countries included.
      # The names from the locale file are read once per locale, and again after +reset+.
      # The names of the registered countries are read on every call, as they can change at any time.
      # The hash is the caller's own; the names in it are frozen.
      def translations(locale)
        synchronized do
          names = @translations_cache[locale] ||= bundled_translations(locale)
          names.merge(registered_translations(locale))
        end
      end

      # Data of the registered countries, except those overriding a built-in one
      def custom_countries
        load_data!
        synchronized { @registered_data.except(*@loaded_country_codes) }
      end

      def datafile_path(file_array)
        File.join(*(@cache_dir + file_array))
      end

      private

      def load_data!
        # Check inside the lock, or a second thread could replace data that already has translations
        synchronized { loaded_data }
      end

      # Call with the lock held
      def loaded_data
        return @cache unless @cache.empty?

        @cache = load_cache %w[countries.json]
        @loaded_country_codes = @cache.keys
        @cache = @cache.merge(@registered_data)
      end

      # Call with the lock held. An unknown locale raises, so it is never cached
      def bundled_translations(locale)
        names = JSON.parse(File.binread(datafile_path(['locales', "#{locale}.json"])))
        names.each_value(&:freeze).freeze
      end

      # Call with the lock held. Names of the custom countries.
      # Frozen copies, so the strings passed to +register+ stay as the caller left them
      def registered_translations(locale)
        return {} if @registered_data.empty?

        loaded_data
        @registered_data.except(*@loaded_country_codes).transform_values do |country|
          (country['translations'][locale] || country['iso_short_name']).dup.freeze
        end
      end

      def sync_translations!
        return unless cache_flush_required?

        synchronized do
          # Read the configuration once: locales assigned meanwhile are left to the next sync
          configuration = ISO3166.configuration
          requested = downcase_locales(configuration.locales)
          loaded = downcase_locales(configuration.loaded_locales)
          next if (requested - loaded).empty? && (loaded - requested).empty?

          update_translations(loaded - requested, requested - loaded)
          configuration.loaded_locales.replace(requested)
        end
      end

      def synchronized(&)
        @mutex.synchronize(&)
      end

      def cached_codes
        @cache.keys
      end

      # Codes that we have translations for in dataset
      def internal_codes
        @loaded_country_codes - @registered_data.keys
      end

      def load_translations(locale)
        load_cache(['locales', "#{locale}.json"])
      end

      def load_cache(file_array)
        file_path = datafile_path(file_array)
        File.exist?(file_path) ? JSON.parse(File.binread(file_path)) : {}
      end

      def deep_stringify_keys(data)
        data.transform_keys!(&:to_s)
        data.transform_values! { |value| value.is_a?(Hash) ? deep_stringify_keys(value) : value }

        data
      end

      def subdivision_file_path(alpha2)
        File.join(File.dirname(__FILE__), 'data', 'subdivisions', "#{alpha2}.yaml")
      end
    end
  end
end
