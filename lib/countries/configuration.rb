# frozen_string_literal: true

module ISO3166
  class << self
    def configuration=(value)
      Data.ensure_mutable!('replacing the configuration')
      Data.st.configuration = value
    end
  end

  def self.configuration
    Data.st.config
  end

  def self.make_ractor_shareable!
    Data.make_shareable!
  end

  def self.reset
    Data.ensure_mutable!('reset')
    self.configuration = Configuration.new
    Data.reset
  end

  def self.configure
    yield(configuration)
  end

  class Configuration
    attr_accessor :loaded_locales

    def initialize
      @loaded_locales = Data.snapshot_loaded_locales&.dup || []
    end

    def locales
      @locales ||= default_locales
    end

    def locales=(value)
      raise ArgumentError, "Expected an Array of locales, got #{value.class}" unless value.is_a?(Array)

      new_locales = value.map(&:to_sym).uniq
      return if new_locales == @locales

      Data.ensure_mutable!('changing locales')
      @locales = new_locales
    end

    # Adds locales a lookup needs; a no-op once the data is shareable, where the snapshot locales apply.
    def add_locales(*added)
      self.locales = (locales + added).uniq unless Data.shared?
    end

    # Enables the integration with the {Money}[https://github.com/RubyMoney/money] gem
    #
    # Please note that it requires you to add "money" gem to your gemfile.
    #
    #   gem "money", "~> 6.9"
    #
    # *WARNING* if you have a top level class named +Money+ you will conflict with this gem.
    #
    # @example
    #   c = ISO3166::Country['us']
    #   c.currency.iso_code # => 'USD'
    #   c.currency.name # => 'United States Dollar'
    #   c.currency.symbol # => '$'
    def enable_currency_extension!
      require 'countries/country/currency_methods'
      ISO3166::Country.prepend(ISO3166::CountryCurrencyMethods)
    end

    private

    # :reek:UtilityFunction
    def default_locales
      return Data.snapshot_locales if Data.snapshot_locales

      locales = if ISO3166.main_ractor? && Object.const_defined?('I18n') && I18n.respond_to?(:available_locales)
                  I18n.available_locales.dup
                else
                  [:en]
                end

      locales.empty? ? [:en] : locales
    end
  end
end
