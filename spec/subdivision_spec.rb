# frozen_string_literal: true

require 'spec_helper'

describe ISO3166::Subdivision do
  before do
    ISO3166::Data.reset
  end

  let(:countries) { ISO3166::Country.all }
  let(:available_types) { [Hash, NilClass] }

  describe 'translations' do
    it 'should be hash or nil' do
      countries.each do |country|
        country.subdivisions.each_value do |region|
          expect(available_types).to include(region.translations.class)
        end
      end
    end
  end

  describe 'translations=' do
    it 'converts the locales to symbols' do
      subdivision = ISO3166::Subdivision.new(name: 'Alexandria', translations: { 'es' => 'Alejandría' })
      expect(subdivision.translations).to eq({ es: 'Alejandría' })
    end

    it 'uses an empty hash if there are none' do
      expect(ISO3166::Subdivision.new(name: 'Alexandria').translations).to eq({})
      expect(ISO3166::Subdivision.new(name: 'Alexandria', translations: nil).translations).to eq({})
    end
  end

  describe 'state codes' do
    it 'should all be strings' do
      countries.each do |country|
        expect(country.subdivisions.keys).to(
          all(be_a(String)),
          "Expected #{country.alpha2.inspect} to have string subdivision \
           codes but had #{country.subdivisions.keys.inspect}"
        )
      end
    end
  end

  describe 'code_with_translations' do
    before { ISO3166.configuration.locales = %i[en pt] }
    it 'returns a hash' do
      expect(ISO3166::Country.new('IT').subdivisions['NA'].code_with_translations).to eq({ 'NA' => { en: 'Naples',
                                                                                                     pt: 'Nápoles' } })
    end
  end

  describe 'match?' do
    before { ISO3166.configuration.locales = %i[en pt] }

    it 'returns true if the name or any translation matches' do
      napoli = ISO3166::Country.new('IT').subdivisions['NA']
      expect(napoli.match?('Naples')).to be true
      expect(napoli.match?('Nápoles')).to be true
      expect(napoli.match?('Nápoles!')).to be false
    end
  end
end
