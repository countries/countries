# frozen_string_literal: true

require 'spec_helper'

describe ISO3166::Data do
  it 'responds to call' do
    data = ISO3166::Data.new('US').call
    expect(data['translated_names']).to be_a Array
  end

  it 'can load selective locales' do
    # ISO3166::Data.update_cache
    ISO3166.configuration.locales = %i[es de en]
    data = ISO3166::Data.new('US').call
    expect(data['translated_names'].size).to eq 3
  end

  it 'can load selective locales and reload efficiently' do
    ISO3166.configuration.locales = %i[es de en]
    data = ISO3166::Data.new('US').call
    expect(data['translations']).to eq(de: 'Vereinigte Staaten', es: 'Estados Unidos', en: 'United States')
    expect(data['translated_names'].sort).to eq ['Vereinigte Staaten', 'Estados Unidos', 'United States'].sort
    ISO3166.configuration.locales = [:en]
    data = ISO3166::Data.new('US').call
    expect(data['translated_names'].size).to eq 1
  end

  it 'keeps translated_names in sync when locales are added and removed' do
    ISO3166.configuration.locales = %i[en]
    expect(ISO3166::Data.new('US').call['translated_names']).to eq ['United States']
    ISO3166.configuration.locales = %i[en de]
    expect(ISO3166::Data.new('US').call['translated_names']).to eq ['United States', 'Vereinigte Staaten']
    ISO3166.configuration.locales = %i[de]
    expect(ISO3166::Data.new('US').call['translated_names']).to eq ['Vereinigte Staaten']
  end

  it 'skips the sync when another thread completed it while waiting for the lock' do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Data.update_cache
    allow(ISO3166::Data).to receive(:cache_flush_required?).and_return(true)
    expect(ISO3166::Data).not_to receive(:update_translations)
    ISO3166::Data.update_cache
  end

  it 'loads locales assigned by another thread during a sync' do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Data.update_cache
    ISO3166.configuration.locales = %i[en fr]
    allow(ISO3166::Data).to receive(:load_cache).and_wrap_original do |original, file_array|
      original.call(file_array).tap do
        ISO3166.configuration.locales = %i[en fr de] if file_array.first == 'locales'
      end
    end
    ISO3166::Data.update_cache
    expect(ISO3166::Country.new('US').translation(:de)).to eq 'Vereinigte Staaten'
  end

  it 'keeps the previous translations when a sync is interrupted' do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Data.update_cache
    allow(ISO3166::Data).to receive(:load_cache).and_call_original
    allow(ISO3166::Data).to receive(:load_cache).with(%w[locales fr.json]).and_raise('interrupted')
    ISO3166.configuration.locales = %i[de fr]
    expect { ISO3166::Data.update_cache }.to raise_error('interrupted')
    ISO3166.configuration.locales = %i[en]
    expect(ISO3166::Country.new('US').translation(:en)).to eq 'United States'
  end

  it 'keeps the previous translations readable during a sync' do
    ISO3166.configuration.locales = %i[en de]
    country = ISO3166::Data.new('US').call
    readable = nil
    allow(ISO3166::Data).to receive(:load_cache).and_wrap_original do |original, file_array|
      readable = country['translations'].keys
      original.call(file_array)
    end
    ISO3166.configuration.locales = %i[fr]
    ISO3166::Data.update_cache
    expect(readable).to match_array %i[en de]
    expect(country['translations'].keys).to eq %i[fr]
  end

  it 'keeps the translations of a configuration that is replaced, then restored' do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Data.update_cache
    configuration = ISO3166.configuration
    ISO3166.configuration = configuration.dup
    ISO3166.configuration.locales = %i[de]
    ISO3166::Data.update_cache
    ISO3166.configuration = configuration
    expect(ISO3166::Country.new('US').translation(:en)).to eq 'United States'
  ensure
    ISO3166.reset
  end

  it 'lists loaded locales in the configured order' do
    ISO3166.configuration.locales = %i[de]
    ISO3166::Data.update_cache
    ISO3166.configuration.locales = %i[en de]
    ISO3166::Data.update_cache
    expect(ISO3166.configuration.loaded_locales).to eq %i[en de]
  end

  it 'only loads subdivision translations for the configured locales' do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Data.reset
    subdivisions = ISO3166::Data.subdivisions('US')
    expect(subdivisions.values.first['translations'].keys).to eq(%i[en])
    ISO3166.configuration.locales = %i[es de en]
    ISO3166::Data.reset
    subdivisions = ISO3166::Data.subdivisions('US')
    expect(subdivisions.values.first['translations'].keys).to eq(%i[es de en])
  end

  describe '#codes' do
    it 'returns an array' do
      data = ISO3166::Data.codes
      expect(data).to be_a Array
      expect(data.size).to eq 249
    end
  end

  it 'finds registered countries until they are unregistered' do
    ISO3166::Data.register(alpha2: 'XX', iso_short_name: 'Custom Country')
    expect(ISO3166::Country.new('XX').iso_short_name).to eq 'Custom Country'
    ISO3166::Data.unregister('XX')
    expect(ISO3166::Country.new('XX')).to be_nil
  end

  it 'returns from register and unregister what they returned before the translations cache' do
    expect(ISO3166::Data.register(alpha2: 'XX', iso_short_name: 'Custom Country')).to include('XX', 'US')
    expect(ISO3166::Data.unregister('XX')).to include('iso_short_name' => 'Custom Country')
    expect(ISO3166::Data.unregister('XX')).to be_nil
  end

  it 'can load another locale after a built-in country is unregistered' do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Data.cache
    ISO3166::Data.unregister('US')
    ISO3166.configuration.locales = %i[en fr]

    expect(ISO3166::Data.loaded_codes).to_not include('US')
    expect(ISO3166::Country['FR'].translations.keys).to eq %i[en fr]
    expect(ISO3166::Country['US']).to be_nil
  ensure
    ISO3166.reset
  end

  it 'skips the locale diff once mixed-case locales are loaded' do
    ISO3166.configuration.locales = %i[en pt-BR]
    expect(ISO3166::Country.new('BR').translation('pt-BR')).to eq 'Brasil'
    expect(ISO3166::Data).not_to receive(:locales_to_load)
    ISO3166::Country.new('BR').data
  end

  it 'finds no country for an unknown code without syncing the locales' do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Data.update_cache
    ISO3166.configuration.locales = %i[en de]
    expect(ISO3166::Country.new('ZZ')).to be_nil
    expect(ISO3166.configuration.loaded_locales).to eq %i[en]
  end

  it 'reads the default locales outside the lock' do
    ISO3166.reset
    allow(ISO3166.configuration).to receive(:default_locales) do
      ISO3166::Data.codes
      %i[en]
    end
    expect(ISO3166::Country.new('US').translation(:en)).to eq 'United States'
  ensure
    ISO3166.reset
  end

  it 'loads the locales again after loaded_locales is emptied' do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Data.update_cache
    ISO3166.configuration.loaded_locales = []
    ISO3166::Data.update_cache
    expect(ISO3166.configuration.loaded_locales).to eq %i[en]
  end

  it 'syncs locales again after the configuration object is replaced' do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Country.new('US')
    ISO3166.configuration = ISO3166::Configuration.new
    ISO3166.configuration.locales = %i[de]
    expect(ISO3166::Country.new('US').translation(:de)).to eq 'Vereinigte Staaten'
  ensure
    ISO3166.reset
  end

  it 'loads locales appended in place to the configured locales' do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Data.update_cache
    ISO3166.configuration.locales << :de
    expect(ISO3166::Country.new('US').translation(:de)).to eq 'Vereinigte Staaten'
  end

  it 'locales will load prior to return results' do
    ISO3166.configuration.locales = %i[es de en]
    ISO3166::Data.update_cache

    ISO3166::Data.update_cache

    ISO3166.configure do |config|
      config.locales = %i[af am ar as az be bg bn br bs ca cs cy da de dz el en
                          eo es et eu fa fi fo fr ga gl gu he hi hr hu hy ia id
                          is it ja ka kk km kn ko ku lt lv mi mk ml mn mr ms mt
                          nb ne nl nn oc or pa pl ps pt ro ru rw si sk sl so sq
                          sr sv sw ta te th ti tk tl tr tt ug uk ve vi wa wo xh
                          zh zu]
    end

    ISO3166::Data.update_cache

    expect(ISO3166::Country.new('DE').translations.size).to eq 92

    expect(ISO3166.configuration.loaded_locales.size).to eq 92
  end

  it 'locales will load prior and be cached' do
    ISO3166.reset
    ISO3166.configuration.locales = %i[es de en]
    expect(ISO3166::Data.send(:locales_to_load)).to eql(%i[es de en])
    ISO3166::Data.update_cache
    ISO3166.configuration.locales = %i[es de en]
    expect(ISO3166::Data.send(:locales_to_load)).to eql([])
  end

  it 'locales will load prior and be cached' do
    ISO3166.reset
    ISO3166.configuration.locales = %i[es de en]
    expect(ISO3166::Data.send(:locales_to_remove)).to eql([])
    expect(ISO3166::Country.new('DE').translation('de')).to eq 'Deutschland'
    ISO3166::Data.update_cache
    ISO3166.configuration.locales = %i[es en]
    expect(ISO3166::Data.send(:locales_to_remove)).to eql([:de])
    expect(ISO3166::Country.new('DE').translation('de')).to eq nil
  end

  describe '#load_cache' do
    it 'will return an empty hash for an unsupported locale' do
      file_array = %w[locales unsupported.json]
      expect(ISO3166::Data.send(:load_cache, file_array)).to eql({})
    end

    it 'will return json for a supported locale' do
      file_array = %w[locales en.json]
      expect(ISO3166::Data.send(:load_cache, file_array)).not_to be_empty
    end
  end

  describe 'hotloading existing data' do
    before do
      ISO3166::Data.register(
        alpha2: 'TW',
        iso_short_name: 'NEW Taiwan',
        subdivisions: {
          CHA: { name: 'New Changhua' },
          CYI: { name: 'New Municipality' }
        },
        translations: {
          'en' => 'NEW Taiwan',
          'de' => 'NEW Taiwan'
        }
      )
    end

    subject { ISO3166::Country.new('TW') }

    it 'can be done' do
      data = ISO3166::Data.new('TW').call
      ISO3166.configuration.locales = %i[es de de]
      expect(data['iso_short_name']).to eq 'NEW Taiwan'
      expect(subject.iso_short_name).to eq 'NEW Taiwan'
      expect(subject.translations).to eq(en: 'NEW Taiwan',
                                         de: 'NEW Taiwan')
      expect(subject.subdivisions.keys).to eq(%w[CHA CYI])
      expect(subject.subdivisions.values.map(&:name)).to eq(['New Changhua', 'New Municipality'])
    end
  end

  describe 'hotloading existing data with symbol keyed translations' do
    before do
      ISO3166::Data.register(
        alpha2: 'TW',
        iso_short_name: 'NEW Taiwan',
        subdivisions: {
          CHA: { name: 'New Changhua', translations: { es: 'Nuevo Changhua' } },
          CYI: { name: 'New Municipality' }
        },
        translations: {
          en: 'NEW Taiwan',
          de: 'NEW Taiwan'
        }
      )
    end

    subject { ISO3166::Country.new('TW') }

    it 'can be done ' do
      data = ISO3166::Data.new('TW').call
      ISO3166.configuration.locales = %i[es de de]
      expect(data['iso_short_name']).to eq 'NEW Taiwan'
      expect(subject.iso_short_name).to eq 'NEW Taiwan'
      expect(subject.translations).to eq(en: 'NEW Taiwan',
                                         de: 'NEW Taiwan')
      expect(subject.subdivisions.keys).to eq(%w[CHA CYI])
      expect(subject.subdivisions.values.map(&:name)).to eq(['New Changhua', 'New Municipality'])
    end

    it 'uses the subdivision translations' do
      expect(subject.subdivision_names(:es)).to eq(['Nuevo Changhua', 'New Municipality'])
      expect(subject.subdivision_names('es')).to eq(['Nuevo Changhua', 'New Municipality'])
    end

    after do
      ISO3166.reset
    end
  end

  describe 'hotloading data' do
    before do
      ISO3166::Data.register(
        alpha2: 'LOL',
        iso_short_name: 'Happy Country',
        subdivisions: {
          LOL1: { name: 'Happy sub1' },
          LOL2: { name: 'Happy sub2' }
        },
        translations: {
          'en' => 'Happy Country',
          'de' => 'glückliches Land'
        }
      )
    end

    subject { ISO3166::Country.new('LOL') }

    it 'can be done' do
      data = ISO3166::Data.new('LOL').call
      expect(data['iso_short_name']).to eq 'Happy Country'
      expect(subject.iso_short_name).to eq 'Happy Country'
      expect(subject.subdivisions.keys).to eq(%w[LOL1 LOL2])
      expect(subject.subdivisions.values.map(&:name)).to eq(['Happy sub1', 'Happy sub2'])
    end

    it 'detect a stale cache' do
      ISO3166::Data.register(alpha2: 'SAD', iso_short_name: 'Sad Country')
      data = ISO3166::Data.new('SAD').call
      expect(data['iso_short_name']).to eq 'Sad Country'
      expect(ISO3166::Country.new('SAD').iso_short_name).to eq 'Sad Country'
      ISO3166::Data.unregister('SAD')
    end

    it 'will not override custom translations' do
      data = ISO3166::Data.new('LOL').call
      expect(data['translations']).to eq(en: 'Happy Country',
                                         de: 'glückliches Land')
      expect(subject.translations).to eq(en: 'Happy Country',
                                         de: 'glückliches Land')
    end

    it 'leaves remain countries intact after a hotload' do
      data = ISO3166::Data.new('US').call
      expect(data).to include('subregion')
    end

    it 'does not mutate the translations hash passed by the caller' do
      translations = { 'en' => 'Happy Country', 'de' => 'glückliches Land' }
      ISO3166::Data.register(alpha2: 'LOL', iso_short_name: 'Happy Country', translations: translations)
      expect(translations.keys).to eq(%w[en de])
    end

    it 'does not mutate the nested hashes passed by the caller' do
      subdivisions = { LOL1: { name: 'Happy sub1', geo: { latitude: 1.5 } } }
      ISO3166::Data.register(alpha2: 'LOL', iso_short_name: 'Happy Country', subdivisions: subdivisions)
      expect(subdivisions).to eq(LOL1: { name: 'Happy sub1', geo: { latitude: 1.5 } })
      expect(subject.subdivisions['LOL1'].geo).to eq('latitude' => 1.5)
    end

    it 'can be undone' do
      ISO3166::Data.unregister('lol')
      data = ISO3166::Data.new('LOL').call
      expect(data).to eq nil
    end

    after do
      ISO3166.reset
    end
  end

  describe 'data checks' do
    context 'subdivision YAML files' do
      it 'has a non-blank code for all subdivisions' do
        Dir['lib/countries/data/subdivisions/*.yaml'].each do |file|
          data = YAML.load_file(file)
          expect(data.values.none? { |s| s['code'].nil? }).to be_truthy, "empty subdivision code in #{file}"
        end
      end

      it 'has a non-blank, lowercase and snake_case type for all subdivisions' do
        Dir['lib/countries/data/subdivisions/*.yaml'].each do |file|
          data = YAML.load_file(file)
          no_type = data.select { |_k, v| v['type'].nil? }
          expect(no_type).to be_empty, "empty subdivision type in #{file} - #{no_type.keys}"
          uppercase = data.select { |_k, v| v['type'] =~ /[A-Z]/ }
          expect(uppercase).to be_empty, "uppercase characters in subdivision type in #{file} - #{uppercase.keys}"
          spaces = data.select { |_k, v| v['type'] =~ /\s/ }
          expect(spaces).to be_empty, "whitespace characters in subdivision type in #{file} - #{spaces.keys}"
        end
      end

      it 'has a non-blank name for all subdivisions' do
        Dir['lib/countries/data/subdivisions/*.yaml'].each do |file|
          data = YAML.load_file(file)
          expect(data.values.none? { |s| s['name'].nil? }).to be_truthy, "empty subdivision name in #{file}"
        end
      end
    end

    context 'cached country subdivision data' do
      before do
        ISO3166.reset
      end

      it 'has a non-blank code for all subdivisions' do
        ISO3166::Country.all.each do |country|
          expect(country.subdivisions.values.none? do |s|
                   s['code'].nil?
                 end).to be_truthy, "empty subdivision code in #{country}"
        end
      end

      it 'has a non-blank name for all subdivisions' do
        ISO3166::Country.all.each do |country|
          expect(country.subdivisions.values.none? do |s|
                   s['name'].nil?
                 end).to be_truthy, "empty subdivision name in #{country}"
        end
      end
    end

    context 'names in Data' do
      it 'should be unique (to allow .find_by_any_name work properly)' do
        names = ISO3166::Data.cache.map do |_k, v|
          [v['iso_short_name'], v['unofficial_names']].flatten.uniq
        end.flatten

        expect(names.size).to eq(names.uniq.size)
      end
    end

    context 'cache files' do
      let(:repo_root) { File.expand_path('..', __dir__) }

      it 'matches the country YAML files in lib/countries/cache/countries.json' do
        country_files = Dir[File.join(repo_root, 'lib/countries/data/countries/*.yaml')]
        expect(country_files).not_to be_empty

        expected = country_files.sort_by { |path| File.basename(path, '.yaml') }.to_h do |path|
          alpha2 = File.basename(path, '.yaml')
          [alpha2, YAML.load_file(path)[alpha2]]
        end
        expected = JSON.parse(expected.to_json)

        cache_path = File.join(repo_root, 'lib/countries/cache/countries.json')
        expect(File.exist?(cache_path)).to be(true),
                                           "Missing lib/countries/cache/countries.json. Run 'bundle exec rake update_cache'."

        cached = JSON.parse(File.read(cache_path, encoding: 'UTF-8'))
        missing = expected.keys - cached.keys
        extra = cached.keys - expected.keys
        expect(missing).to be_empty,
                           "lib/countries/cache/countries.json is missing countries: #{missing.join(', ')}. " \
                           "Run 'bundle exec rake update_cache'."
        expect(extra).to be_empty,
                         "lib/countries/cache/countries.json has extra countries: #{extra.join(', ')}. " \
                         "Run 'bundle exec rake update_cache'."
        expect(cached.keys).to eq(expected.keys),
                               'lib/countries/cache/countries.json keys are out of order. ' \
                               "Run 'bundle exec rake update_cache'."

        stale = expected.each_key.reject { |alpha2| cached[alpha2] == expected[alpha2] }
        expect(stale).to be_empty,
                         "lib/countries/cache/countries.json is out of date for: #{stale.join(', ')}. " \
                         "Run 'bundle exec rake update_cache'."
      end

      it 'matches the translation YAML files in lib/countries/cache/locales/*.json' do
        yaml_files = Dir[File.join(repo_root, 'lib/countries/data/translations/countries-*.yaml')]
        expect(yaml_files).not_to be_empty

        expected_files = yaml_files.to_h do |path|
          locale = File.basename(path, '.yaml').delete_prefix('countries-').downcase.tr('_', '-')
          ["lib/countries/cache/locales/#{locale}.json", path]
        end

        actual_files = Dir[File.join(repo_root, 'lib/countries/cache/locales/*.json')]
                       .map { |path| path.delete_prefix("#{repo_root}/") }
                       .sort
        expected_paths = expected_files.keys.sort
        missing = expected_paths - actual_files
        extra = actual_files - expected_paths
        expect(missing).to be_empty,
                           "Missing locale cache files: #{missing.join(', ')}. Run 'bundle exec rake update_cache'."
        expect(extra).to be_empty,
                         "Extra locale cache files: #{extra.join(', ')}. " \
                         'Remove stale files from lib/countries/cache/locales/.'

        stale = expected_files.each_with_object([]) do |(relative_cache_path, yaml_path), mismatched|
          expected = JSON.parse(YAML.load_file(yaml_path).to_json)
          cached = JSON.parse(File.read(File.join(repo_root, relative_cache_path), encoding: 'UTF-8'))
          mismatched << relative_cache_path unless cached == expected
        end
        expect(stale).to be_empty,
                         "Out-of-date locale cache files: #{stale.join(', ')}. Run 'bundle exec rake update_cache'."
      end
    end
  end
end
