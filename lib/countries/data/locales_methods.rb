# frozen_string_literal: true

module ISO3166
  module LocalesMethods
    private

    def cache_flush_required?
      config = ISO3166.configuration
      locales = config.locales
      loaded = config.loaded_locales
      return false if locales == loaded
      return false if @synced_locales == locales && @synced_loaded_locales == loaded

      !locales_to_load.empty? || !locales_to_remove.empty?
    end

    def mark_locales_synced!
      config = ISO3166.configuration
      @synced_locales = config.locales.dup
      @synced_loaded_locales = config.loaded_locales.dup
    end

    def reset_locales_sync!
      @synced_locales = nil
      @synced_loaded_locales = nil
    end

    def locales_to_load
      requested_locales - loaded_locales
    end

    def locales_to_remove
      loaded_locales - requested_locales
    end

    # :reek:UtilityFunction
    def requested_locales
      ISO3166.configuration.locales.map { |locale| locale.match?(/[A-Z]/) ? locale.downcase : locale }
    end

    # :reek:UtilityFunction
    def loaded_locales
      ISO3166.configuration.loaded_locales.map { |locale| locale.match?(/[A-Z]/) ? locale.downcase : locale }
    end
  end
end
