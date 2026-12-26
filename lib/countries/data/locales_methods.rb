# frozen_string_literal: true

module ISO3166
  module LocalesMethods
    private

    def locales_to_load(config = ISO3166.configuration)
      requested_locales(config) - loaded_locales(config)
    end

    def locales_to_remove(config = ISO3166.configuration)
      loaded_locales(config) - requested_locales(config)
    end

    # :reek:UtilityFunction
    def requested_locales(config)
      config.locales.map { |locale| locale.match?(/[A-Z]/) ? locale.downcase : locale }
    end

    # :reek:UtilityFunction
    def loaded_locales(config)
      config.loaded_locales.map { |locale| locale.match?(/[A-Z]/) ? locale.downcase : locale }
    end
  end
end
