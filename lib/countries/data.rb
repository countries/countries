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
        @registered_data[alpha2] = deep_stringify_keys(data.except('translations', :translations))
        translations = (data['translations'] || data[:translations] || {}).transform_keys(&:to_sym)
        @registered_data[alpha2]['translations'] = Translations.new.merge(translations)
        merged = @cache = cache.merge(@registered_data)
        clear_translations_cache
        merged
      end

      # Removes a country from the loaded data
      def unregister(alpha2)
        alpha2 = alpha2.to_s.upcase
        @cache.delete(alpha2)
        removed = @registered_data.delete(alpha2)
        clear_translations_cache
        removed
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
      # Built once per locale, and again after +register+, +unregister+ or +reset+.
      # The hash is the caller's own copy; the names are shared with the cache, and frozen.
      def translations(locale)
        synchronized { @translations_cache[locale] ||= build_translations(locale) }.dup
      end

      def datafile_path(file_array)
        File.join(*(@cache_dir + file_array))
      end

      private

      def clear_translations_cache
        synchronized { @translations_cache = {} }
      end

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
      def build_translations(locale)
        names = JSON.parse(File.binread(datafile_path(['locales', "#{locale}.json"])))
        names.each_value(&:freeze)
        names.merge!(registered_translations(locale)).freeze
      end

      # Names of the registered countries that are not in the dataset.
      # Frozen copies, so the strings passed to +register+ stay as the caller left them
      def registered_translations(locale)
        data = loaded_data
        (data.keys - @loaded_country_codes).filter_map do |alpha2|
          # +unregister+ deletes without the lock, so the code may be gone by now
          country = data[alpha2] or next
          name = country['translations'][locale] || country['iso_short_name']
          [alpha2, name.dup.freeze]
        end.to_h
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
