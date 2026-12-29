# frozen_string_literal: true

require 'spec_helper'
NUM_OF_COUNTRIES = 249
describe ISO3166::Country do
  before do
    ISO3166.configuration.locales = %i[en]
    ISO3166::Data.reset
    ISO3166.configuration.enable_currency_extension!
  end

  let(:country) { ISO3166::Country.search('US') }

  it 'handles respond_to_missing values' do
    expect(described_class.respond_to?(:arr)).not_to be_nil
  end

  it 'allows to create a country object from a symbol representation of the alpha2 code' do
    country = described_class.new(:us)
    expect(country.data).not_to be_nil
  end

  it 'returns nil from search/[] for non-string queries instead of raising' do
    expect(described_class.search(840)).to be_nil
    expect(described_class[840]).to be_nil
    expect(described_class.search(1.5)).to be_nil
    expect(described_class.search([])).to be_nil
    expect(described_class.search(true)).to be_nil
    expect(described_class.search(nil)).to be_nil
  end

  it 'allows to create a country object from a lowercase alpha2 code' do
    country = described_class.new('us')
    expect(country.data).not_to be_nil
  end

  it 'allows countries to be compared' do
    c1 = ISO3166::Country.new('US')
    c2 = ISO3166::Country.new('US')
    c3 = ISO3166::Country.new('AU')
    expect(c1).to eq(c2)
    expect(c1).to_not eq(nil)
    expect(c1.hash).to eq(c2.hash)
    expect(c3.hash).to_not eq(c2.hash)

    hsh = {}
    hsh[c1] = 1
    hsh[c2] = 2
    expect(hsh.keys.count).to eq 1
  end

  it 'should return 3166 number' do
    expect(country.number).to eq('840')
  end

  it 'should return 3166 alpha2 code' do
    expect(country.alpha2).to eq('US')
  end

  it 'should return 3166 alpha3 code' do
    expect(country.alpha3).to eq('USA')
  end

  it 'should return 3166 iso_short_name' do
    expect(country.iso_short_name).to eq('United States of America')
  end

  it 'should return 3166 iso_short_name_lower_case if available' do
    expect(country.iso_short_name_lower_case).to eq('United States of America (the)')
    portugal = ISO3166::Country.new('PT')
    expect(portugal.iso_short_name_lower_case).to eq('Portugal')
  end

  it 'should return alternate names' do
    expect(country.unofficial_names).to eq(['United States',
                                            'United States of America', 'USA',
                                            'Vereinigte Staaten von Amerika',
                                            'États-Unis', 'Estados Unidos',
                                            'アメリカ合衆国', 'Verenigde Staten',
                                            'Соединенные Штаты Америки'])
  end

  it 'should return latitude' do
    expect(country.latitude).to eq(37.09024)
  end

  it 'should return longitude' do
    expect(country.longitude).to eq(-95.712891)
  end

  it 'should return bounds' do
    expect(country.bounds['northeast']['lat']).to eq(71.3577635769)
  end

  it 'should return continent' do
    expect(country.continent).to eq('North America')
  end

  it 'should return distance unit' do
    expect(country.distance_unit).to eq('MI')
  end

  it 'knows about whether or not the country uses postal codes' do
    expect(country.zip).to be_truthy
  end

  it 'knows when a country does not require postal codes' do
    antarctica = ISO3166::Country.search('AQ')
    expect(antarctica.postal_code).to eq(false)
  end

  it 'knows about the country postal code format' do
    expect(country.postal_code_format).to_not be_nil

    regex = Regexp.new(country.postal_code_format)
    expect(regex).to match('12345-6789')
    expect(regex).not_to match('12345-67890')
    # Anchored with \z (not \Z) so a trailing newline is rejected. Fixes #902
    expect(regex).not_to match("12345-6789\n")

    antarctica = ISO3166::Country.search('AQ')
    expect(antarctica.postal_code_format).to be_nil
  end

  it 'should return region' do
    expect(country.region).to eq('Americas')
  end

  it 'should return subregion' do
    expect(country.subregion).to eq('Northern America')
  end

  it 'should return vehicle registration code' do
    expect(country.vehicle_registration_code).to eq('USA')
  end

  it 'should return world region' do
    expect(country.world_region).to eq('AMER')
  end

  context 'with Türkiye' do
    let(:country) { ISO3166::Country.search('TR') }

    it 'should indicate EMEA as the world region' do
      expect(country.world_region).to eq('EMEA')
    end

    it 'has iso_short_name Türkiye' do
      expect(country.iso_short_name).to eq('Türkiye')
    end

    it 'has iso_long_name Republic of Türkiye' do
      expect(country.iso_long_name).to eq('The Republic of Türkiye')
    end
  end

  context 'with Japan' do
    let(:country) { ISO3166::Country.search('JP') }

    it 'should indicate APAC as the world region' do
      expect(country.world_region).to eq('APAC')
    end
  end

  context 'with Belgium' do
    let(:country) { ISO3166::Country.search('BE') }

    it 'should return its local names based on its languages' do
      expect(country.local_names).to match_array(%w[België Belgique Belgien])
    end

    it 'should return its first local name' do
      expect(country.local_name).to eq('België')
    end

    context 'when only English is loaded' do
      it 'should return the local names of a country from Country.all' do
        belgium = ISO3166::Country.all.find { |c| c.alpha2 == 'BE' }

        expect(belgium.local_names).to eq(%w[België Belgique Belgien])
      end

      it 'should return the local names of a country from a finder' do
        expect(ISO3166::Country.find_country_by_alpha3('BEL').local_names).to eq(%w[België Belgique Belgien])
      end

      it 'should return the local names of every country from Country.all' do
        local_names = ISO3166::Country.all.to_h { |c| [c.alpha2, c.local_name] }

        expect(local_names).to include('DE' => 'Deutschland', 'FR' => 'France', 'JP' => '日本')
      end
    end
  end

  context 'with Brazil' do
    context 'with pt-BR translation' do
      before do
        ISO3166::Data.register(
          alpha2: 'BR2',
          iso_short_name: 'Brazil',
          languages_official: %w[pt-BR],
          translations: {
            'pt-BR' => 'Translation for pt-BR',
            'pt' => 'Translation for pt'
          }
        )
      end

      let(:country) { ISO3166::Country.search('BR2') }

      it 'should return its local name based on its language' do
        expect(country.local_names).to match_array(['Translation for pt-BR'])
      end

      after do
        ISO3166::Data.unregister('BR2')
      end
    end

    context 'without pt-BR translation' do
      before do
        ISO3166::Data.register(
          alpha2: 'BR2',
          iso_short_name: 'Brazil',
          languages_official: %w[pt-BR],
          translations: {
            'pt' => 'Translation for pt'
          }
        )
      end

      let(:country) { ISO3166::Country.search('BR2') }

      it 'should return its local name based on its language' do
        expect(country.local_names).to match_array(['Translation for pt'])
      end

      after do
        ISO3166::Data.unregister('BR2')
      end
    end
  end

  it 'should return ioc code' do
    expect(country.ioc).to eq('USA')
  end

  it 'should return UN/LOCODE' do
    expect(country.un_locode).to eq('US')
  end

  it 'should be identical to itself' do
    expect(country).to eq(ISO3166::Country.search('US'))
  end

  it 'should return language' do
    expect(country.languages[0]).to eq('en')
  end

  describe 'e164' do
    it 'should return country_code' do
      expect(country.country_code).to eq('1')
    end

    it 'should return national_destination_code_lengths' do
      expect(country.national_destination_code_lengths).to eq([3])
    end

    it 'should return national_number_lengths' do
      expect(country.national_number_lengths).to eq([10])
    end

    it 'should return international_prefix' do
      expect(country.international_prefix).to eq('011')
    end

    it 'should return national_prefix' do
      expect(country.national_prefix).to eq('1')
    end
  end

  describe 'subdivisions' do
    let(:virginia) { country.subdivisions['VA'] }
    it 'should return an empty hash for a country with no ISO3166-2' do
      expect(ISO3166::Country.search('VA').subdivisions.size).to eq(0)
    end

    it 'should return a hash with all sub divisions' do
      expect(country.subdivisions.size).to eq(57)
    end

    it 'should be a subdivision object' do
      expect(virginia).to be_a(ISO3166::Subdivision)
    end

    it 'should have a name' do
      expect(virginia.name).to eq('Virginia')
    end

    it 'should have a code' do
      expect(virginia.code).to eq('VA')
    end

    it 'should behave like a hash' do
      expect(virginia['name']).to eq('Virginia')
    end
  end

  describe 'subdivision_types' do
    it 'should return an array of subdivision types' do
      expect(country.subdivision_types).to contain_exactly('district', 'state', 'outlying_area')
    end

    it 'should return an array of subdivision types even if there is only a single type' do
      expect(ISO3166::Country['LI'].subdivision_types).to contain_exactly('commune')
    end

    it 'should return an empty array if country has no subdivisions' do
      expect(ISO3166::Country['AS'].subdivisions?).to be_falsey
      expect(ISO3166::Country['AS'].subdivision_types).to eq([])
    end
  end

  describe 'subdivisions_of_types' do
    it 'given a single type, should return an array of subdivisions that match the type' do
      us_states = country.subdivisions_of_types(%w[state])
      expect(us_states.size).to eq(50)
      dc = country.subdivisions_of_types(%w[district])
      expect(dc.size).to eq(1)
    end

    it 'given multiple types, should return an array of subdivisions matching the types' do
      us_states_plus_dc = country.subdivisions_of_types(%w[state district])
      expect(us_states_plus_dc.size).to eq(51)
    end

    it 'given multiple types where at least one does not exist for that country, should work without issue' do
      us_states_plus_dc = country.subdivisions_of_types(%w[state district governorate])
      expect(us_states_plus_dc.size).to eq(51)
    end

    it 'given only types that do not exist for that country, should return an empty collection' do
      should_be_empty = ISO3166::Country['PT'].subdivisions_of_types(%w[state county])
      expect(should_be_empty).to be_empty
    end
  end

  describe 'Philippine provinces' do
    let(:philippines) { ISO3166::Country['PH'] }

    it 'includes Maguindanao del Norte and Maguindanao del Sur' do
      {
        'MGN' => 'Maguindanao del Norte',
        'MGS' => 'Maguindanao del Sur'
      }.each do |code, name|
        subdivision = philippines.subdivisions[code]
        expect(subdivision.name).to eq(name)
        expect(subdivision.type).to eq('province')
        expect(philippines.find_subdivision_by_name(name).code).to eq(code)
      end
    end

    it 'uses Davao de Oro as the name of COM and still finds it by its old name' do
      expect(philippines.subdivisions['COM'].name).to eq('Davao de Oro')
      expect(philippines.find_subdivision_by_name('Compostela Valley').code).to eq('COM')
    end
  end
  
  describe 'Indonesian provinces' do
    let(:indonesia) { ISO3166::Country['ID'] }

    it 'includes the 38 provinces, counting the capital and special regions' do
      provinces = indonesia.subdivisions_of_types(%w[province capital_region special_region])
      expect(provinces.size).to eq(38)
    end

    it 'includes the four provinces created in 2022' do
      {
        'PD' => 'Papua Barat Daya',
        'PE' => 'Papua Pegunungan',
        'PS' => 'Papua Selatan',
        'PT' => 'Papua Tengah'
      }.each do |code, name|
        subdivision = indonesia.subdivisions[code]
        expect(subdivision.name).to eq(name)
        expect(subdivision.type).to eq('province')
        expect(indonesia.find_subdivision_by_name(name).code).to eq(code)
      end
    end
  end

  describe 'Algerian provinces' do
    let(:algeria) { ISO3166::Country['DZ'] }

    it 'includes the 58 provinces' do
      expect(algeria.subdivisions_of_types(%w[province]).size).to eq(58)
    end

    it 'includes the ten provinces created in 2019' do
      {
        '49' => 'Timimoun',
        '50' => 'Bordj Badji Mokhtar',
        '51' => 'Ouled Djellal',
        '52' => 'Béni Abbès',
        '53' => 'In Salah',
        '54' => 'In Guezzam',
        '55' => 'Touggourt',
        '56' => 'Djanet',
        '57' => 'El Meghaier',
        '58' => 'El Meniaa'
      }.each do |code, name|
        subdivision = algeria.subdivisions[code]
        expect(subdivision.name).to eq(name)
        expect(subdivision.type).to eq('province')
        expect(algeria.find_subdivision_by_name(name).code).to eq(code)
      end
    end
  end

  describe 'humanized_subdivision_types' do
    it 'should return an array of humanized subdivision types' do
      expect(country.humanized_subdivision_types).to contain_exactly('District', 'State', 'Outlying area')
    end

    it 'should return an array of subdivision types even if there is only a single type' do
      expect(ISO3166::Country['LI'].humanized_subdivision_types).to contain_exactly('Commune')
    end

    it 'should return an empty array if country has no subdivisions' do
      expect(ISO3166::Country['AS'].subdivisions?).to be_falsey
      expect(ISO3166::Country['AS'].humanized_subdivision_types).to eq([])
    end

    it 'uses String#humanize when it is available (e.g. ActiveSupport)' do
      added = !String.method_defined?(:humanize)
      String.class_eval { def humanize = tr('_', ' ').capitalize } if added
      expect(country.humanized_subdivision_types).to contain_exactly('District', 'State', 'Outlying area')
    ensure
      String.send(:remove_method, :humanize) if added
    end
  end

  describe 'subdivision_names_with_codes' do
    it 'should return an alphabetized list of all subdivisions names with codes' do
      subdivisions = ISO3166::Country.search('EG').subdivision_names_with_codes
      expect(subdivisions).to be_an(Array)
      expect(subdivisions.first[0]).to be_a(String)
      expect(subdivisions.size).to eq(27)
      expect(subdivisions.first[0]).to eq('Alexandria')
    end

    it 'should return an alphabetized list of subdivision names translated to current locale with codes' do
      ISO3166.configuration.locales = %i[es de en]
      ISO3166::Data.reset

      subdivisions = ISO3166::Country.search('EG').subdivision_names_with_codes(:es)
      expect(subdivisions).to be_an(Array)
      expect(subdivisions.first[0]).to be_a(String)
      expect(subdivisions.size).to eq(27)
      expect(subdivisions.first[0]).to eq('Alejandría')
    end

    it 'accepts the locale as a string' do
      ISO3166.configuration.locales = %i[es de en]
      ISO3166::Data.reset

      subdivisions = ISO3166::Country.search('EG').subdivision_names_with_codes('es')
      expect(subdivisions.first[0]).to eq('Alejandría')
    end

    it 'returns the names without translations if the locale is nil' do
      expect(ISO3166::Country.search('EG').subdivision_names_with_codes(nil)).to eq(ISO3166::Country.search('EG').subdivision_names_with_codes(:xx))
    end

    it 'falls back to the base subdivision name if the translation is missing' do
      ISO3166.configuration.locales = %i[af]
      ISO3166::Data.reset

      subdivisions = ISO3166::Country.search('EG').subdivision_names_with_codes(:af)
      expect(subdivisions).to be_an(Array)
      expect(subdivisions.first[0]).to be_a(String)
      expect(subdivisions.size).to eq(27)
      expect(subdivisions.first[0]).to eq('Al Iskandariyah')
    end
  end

  describe 'subdivision_names' do
    it 'should return an alphabetized list of all subdivisions names' do
      subdivisions = ISO3166::Country.search('EG').subdivision_names
      expect(subdivisions).to be_an(Array)
      expect(subdivisions.first).to be_a(String)
      expect(subdivisions.size).to eq(27)
      expect(subdivisions.first).to eq('Alexandria')
    end

    it 'should return an alphabetized list of subdivision names translated to current locale with codes' do
      ISO3166.configuration.locales = %i[es de en]
      ISO3166::Data.reset

      subdivisions = ISO3166::Country.search('EG').subdivision_names(:es)
      expect(subdivisions).to be_an(Array)
      expect(subdivisions.first).to be_a(String)
      expect(subdivisions.size).to eq(27)
      expect(subdivisions.first).to eq('Alejandría')
    end

    it 'accepts the locale as a string' do
      ISO3166.configuration.locales = %i[es de en]
      ISO3166::Data.reset

      subdivisions = ISO3166::Country.search('EG').subdivision_names('es')
      expect(subdivisions.first).to eq('Alejandría')
    end

    it 'returns the names without translations if the locale is nil' do
      expect(ISO3166::Country.search('EG').subdivision_names(nil)).to eq(ISO3166::Country.search('EG').subdivision_names(:xx))
    end

    it 'falls back to the base subdivision name if the translation is missing' do
      ISO3166.configuration.locales = %i[af]
      ISO3166::Data.reset

      subdivisions = ISO3166::Country.search('EG').subdivision_names(:af)
      expect(subdivisions).to be_an(Array)
      expect(subdivisions.first).to be_a(String)
      expect(subdivisions.size).to eq(27)
      expect(subdivisions.first).to eq('Al Iskandariyah')
    end
  end

  describe 'valid?' do
    it 'should return true if country is valid' do
      expect(ISO3166::Country.new('US')).to be_valid
    end

    it 'should return false if country is invalid' do
      expect(ISO3166::Country.new({})).not_to be_valid
    end
  end

  describe 'new' do
    it 'should return new country object when a valid alpha2 string is passed' do
      expect(ISO3166::Country.new('US')).to be_a(ISO3166::Country)
    end

    it 'should return nil when an invalid alpha2 string is passed' do
      expect(ISO3166::Country.new('fubar')).to be_nil
    end

    it 'should return new country object when a valid alpha2 symbol is passed' do
      expect(ISO3166::Country.new(:us)).to be_a(ISO3166::Country)
    end

    it 'should return nil when an invalid alpha2 symbol is passed' do
      expect(ISO3166::Country.new(:fubar)).to be_nil
    end
  end

  describe 'compare' do
    it 'should compare itself with other countries by its name' do
      canada = ISO3166::Country.search('CA')
      mexico = ISO3166::Country.search('MX')
      expect(mexico <=> canada).to eq(1)
      expect(canada <=> mexico).to eq(-1)
    end
  end

  describe 'all' do
    it 'should return an array list of all countries' do
      countries = ISO3166::Country.all
      expect(countries).to be_an(Array)
      expect(countries.first).to be_an(ISO3166::Country)
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end

    it 'should allow to customize each country representation passing a block to the method' do
      countries = ISO3166::Country.all { |country, data| [data['iso_short_name'], country, data['country_code']] }
      expect(countries).to be_an(Array)
      expect(countries.first).to be_an(Array)
      expect(countries.first.size).to eq(3)
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end
  end

  describe 'all_translated' do
    it 'should return an alphabetized list of all country names translated to the selected locale' do
      countries = ISO3166::Country.all_translated('pt')
      expect(countries).to be_an(Array)
      expect(countries.first).to be_a(String)
      expect(countries.first).to eq('Andorra')
      # countries missing the desired locale will not be added to the list
      # so all 250 countries may not be returned, 'pt' returns 249, for example
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end

    it 'should return an alphabetized list of all country names in English if no locale is passed' do
      countries = ISO3166::Country.all_translated
      expect(countries).to be_an(Array)
      expect(countries.first).to be_a(String)
      expect(countries.first).to eq('Andorra')
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end

    context 'with custom countries' do
      before do
        ISO3166::Data.register(
          alpha2: 'XX',
          iso_short_name: 'Custom Country',
          translations: { 'en' => 'Custom Country' }
        )
      end

      it 'should include custom registered countries' do
        custom_country = ISO3166::Country.find_by_alpha2('XX')[1]
        countries = ISO3166::Country.all_translated
        expect(countries).to include(custom_country['iso_short_name'])
      end

      after do
        ISO3166::Data.unregister('XX')
      end
    end
  end

  describe 'all_names_with_codes' do
    require 'active_support/core_ext/string/output_safety'
    it 'should return an alphabetized list of all country names with ISOCODE alpha2' do
      countries = ISO3166::Country.all_names_with_codes
      expect(countries).to be_an(Array)
      expect(countries.first[0]).to be_a(String)
      expect(countries.first[0]).to eq('Afghanistan')
      expect(countries.first[1]).to be_a(String)
      expect(countries.first[1]).to eq('AF')
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
      expect(countries.any? { |pair| !pair[0].html_safe? }).to eq(false)
    end

    it 'should return an alphabetized list of all country names translated to current locale with ISOCODE alpha2' do
      ISO3166.configuration.locales = %i[es de en]

      countries = ISO3166::Country.all_names_with_codes(:es)
      expect(countries).to be_an(Array)
      expect(countries.first[0]).to be_a(String)
      expect(countries.first[0]).to eq('Afganistán')
      expect(countries.first[1]).to be_a(String)
      expect(countries.first[1]).to eq('AF')
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end
  end

  describe 'all_names_with_codes_without_active_support' do
    it 'should return an alphabetized list of all country names with ISOCODE alpha2' do
      countries = ISO3166::Country.all_names_with_codes
      expect(countries).to be_an(Array)
      expect(countries.first[0]).to be_a(String)
      expect(countries.first[0]).to eq('Afghanistan')
      expect(countries.first[1]).to be_a(String)
      expect(countries.first[1]).to eq('AF')
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end

    it 'should return an alphabetized list of all country names translated to current locale with ISOCODE alpha2' do
      ISO3166.configuration.locales = %i[es de en]

      countries = ISO3166::Country.all_names_with_codes(:es)
      expect(countries).to be_an(Array)
      expect(countries.first[0]).to be_a(String)
      expect(countries.first[0]).to eq('Afganistán')
      expect(countries.first[1]).to be_a(String)
      expect(countries.first[1]).to eq('AF')
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end
  end

  describe 'all_names_with_alpha_3_codes' do
    require 'active_support/core_ext/string/output_safety'
    it 'should return an alphabetized list of all country names with ISOCODE alpha3' do
      countries = ISO3166::Country.all_names_with_alpha_3_codes
      expect(countries).to be_an(Array)
      expect(countries.first[0]).to be_a(String)
      expect(countries.first[0]).to eq('Afghanistan')
      expect(countries.first[1]).to be_a(String)
      expect(countries.first[1]).to eq('AFG')
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
      expect(countries.any? { |pair| !pair[0].html_safe? }).to eq(false)
    end

    it 'should return an alphabetized list of all country names translated to current locale with ISOCODE alpha3' do
      ISO3166.configuration.locales = %i[es de en]

      countries = ISO3166::Country.all_names_with_alpha_3_codes(:es)
      expect(countries).to be_an(Array)
      expect(countries.first[0]).to be_a(String)
      expect(countries.first[0]).to eq('Afganistán')
      expect(countries.first[1]).to be_a(String)
      expect(countries.first[1]).to eq('AFG')
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end
  end

  describe 'all_names_with_alpha_3_codes_without_active_support' do
    it 'should return an alphabetized list of all country names with ISOCODE alpha3' do
      countries = ISO3166::Country.all_names_with_alpha_3_codes
      expect(countries).to be_an(Array)
      expect(countries.first[0]).to be_a(String)
      expect(countries.first[0]).to eq('Afghanistan')
      expect(countries.first[1]).to be_a(String)
      expect(countries.first[1]).to eq('AFG')
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end

    it 'should return an alphabetized list of all country names translated to current locale with ISOCODE alpha3' do
      ISO3166.configuration.locales = %i[es de en]

      countries = ISO3166::Country.all_names_with_alpha_3_codes(:es)
      expect(countries).to be_an(Array)
      expect(countries.first[0]).to be_a(String)
      expect(countries.first[0]).to eq('Afganistán')
      expect(countries.first[1]).to be_a(String)
      expect(countries.first[1]).to eq('AFG')
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end
  end

  describe 'common_name' do
    it 'returns the English common name for the country' do
      expect(ISO3166::Country['US'].common_name).to eq('United States')
      expect(ISO3166::Country['DE'].common_name).to eq('Germany')
    end

    it 'adds :en to the configured locales' do
      ISO3166.configuration.locales = %i[de]
      ISO3166::Country['US'].common_name
      expect(ISO3166.configuration.locales).to include(:en)
    end

    context 'when English is not loaded' do
      before do
        ISO3166.reset
        ISO3166.configuration.locales = %i[fr]
      end

      after { ISO3166.reset }

      it 'returns the English name on the first call' do
        expect(ISO3166::Country['AD'].common_name).to eq('Andorra')
      end

      it 'returns the English name of every country from Country.all' do
        expect(ISO3166::Country.all.map(&:common_name)).to all(be_a(String))
      end

      it 'finds a country by its common name' do
        expect(ISO3166::Country.find_country_by_common_name('Andorra')).to eq(ISO3166::Country['AD'])
      end
    end
  end

  describe 'translation' do
    it 'should return the localized name for a country to the selected locale' do
      ISO3166.configuration.locales = %i[es de en]
      countries = ISO3166::Country.new(:de).translation('de')
      expect(countries).to be_an(String)
      expect(countries).to eq('Deutschland')
    end

    it 'should return the localized name for a country in English' do
      countries = ISO3166::Country.new(:de).translation
      expect(countries).to be_an(String)
      expect(countries).to eq('Germany')
    end

    it 'should return nil when a translation is not found' do
      countries = ISO3166::Country.new(:de).translation('xxx')
      expect(countries).to be_nil
    end

    context 'should return variant locales' do
      it 'should return different value for Chinese variants' do
        ISO3166.configuration.locales = %i[zh-cn zh-hk zh-tw]
        name_cn = ISO3166::Country['TW'].translation('zh-cn')
        name_hk = ISO3166::Country['TW'].translation('zh-hk')
        name_tw = ISO3166::Country['TW'].translation('zh-tw')
        expect([name_cn, name_hk, name_tw].uniq.size).to eql 3
      end

      it 'should return different value for Portuguese variants' do
        ISO3166.configuration.locales = %i[pt pt-br]
        name_pt = ISO3166::Country['BY'].translation('pt')
        name_br = ISO3166::Country['BY'].translation('pt-br')
        expect([name_pt, name_br].uniq.size).to eql 2
      end
    end
  end

  describe 'translations' do
    it 'should return an hash of all country names translated to the selected locale' do
      countries = ISO3166::Country.translations('pt')
      expect(countries).to be_an(Hash)
      expect(countries.first[0]).to eq('AD')
      expect(countries.first).to eq(%w[AD Andorra])
      # countries missing the desired locale will not be added to the list
      # so all 250 countries may not be returned, 'pt' returns 249, for example
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end

    it 'should return an hash of all country names in English if no locale is passed' do
      countries = ISO3166::Country.translations
      expect(countries).to be_an(Hash)
      expect(countries.first[0]).to eq('AD')
      expect(countries.first).to eq(%w[AD Andorra])
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end

    it 'should return an hash of all country names translated to the selected locale when locale is a symbol' do
      countries = ISO3166::Country.translations(:pt)
      expect(countries).to be_an(Hash)
      expect(countries.first[0]).to eq('AD')
      expect(countries.first).to eq(%w[AD Andorra])
      # countries missing the desired locale will not be added to the list
      # so all 250 countries may not be returned, 'pt' returns 249, for example
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end

    it 'should return an hash of all country names translated to the selected locale when locale is symbol with uppercase chars' do
      countries = ISO3166::Country.translations(:Pt)
      expect(countries).to be_an(Hash)
      expect(countries.first[0]).to eq('AD')
      expect(countries.first).to eq(%w[AD Andorra])
      # countries missing the desired locale will not be added to the list
      # so all 250 countries may not be returned, 'pt' returns 249, for example
      expect(countries.size).to eq(NUM_OF_COUNTRIES)
    end

    context 'with caching' do
      before do
        ISO3166::Data.reset
        allow(File).to receive(:binread).and_call_original
      end

      it 'should read and parse the locale file only once for repeated calls' do
        3.times { ISO3166::Country.translations('pt') }
        expect(File).to have_received(:binread).with(end_with('locales/pt.json')).once
      end

      it 'should use one cache entry for all spellings of the same locale' do
        ISO3166::Country.translations('pt')
        ISO3166::Country.translations(:pt)
        ISO3166::Country.translations(:Pt)
        expect(File).to have_received(:binread).with(end_with('locales/pt.json')).once
      end

      it 'should return a copy so callers cannot mutate the cached translations' do
        countries = ISO3166::Country.translations('pt')
        countries['AD'] = 'Mutated'
        countries.delete('AF')
        expect(ISO3166::Country.translations('pt')['AD']).to eq('Andorra')
        expect(ISO3166::Country.translations('pt')).to have_key('AF')
      end

      it 'should not let callers change the cached names in place' do
        expect { ISO3166::Country.translations('pt')['AD'] << 'X' }.to raise_error(FrozenError)
        expect(ISO3166::Country.translations('pt')['AD']).to eq('Andorra')
      end

      it 'should return UTF-8 names' do
        name = ISO3166::Country.translations('pt')['AX']
        expect(name.encoding).to eq(Encoding::UTF_8)
        expect(name).to be_valid_encoding
      end

      it 'should read the locale file again after a reset' do
        ISO3166::Country.translations('pt')
        ISO3166::Data.reset
        ISO3166::Country.translations('pt')
        expect(File).to have_received(:binread).with(end_with('locales/pt.json')).twice
      end

      it 'should raise for an unknown locale, every time' do
        2.times { expect { ISO3166::Country.translations('xx') }.to raise_error(Errno::ENOENT) }
      end

      it 'should build each locale once when threads ask for it together' do
        Array.new(8) { Thread.new { ISO3166::Country.translations('pt') } }.each(&:join)
        expect(File).to have_received(:binread).with(end_with('locales/pt.json')).once
      end

      context 'with custom countries' do
        after do
          ISO3166::Data.unregister('XX')
        end

        it 'should include countries registered after the cache was warmed' do
          expect(ISO3166::Country.translations).not_to have_key('XX')
          ISO3166::Data.register(
            alpha2: 'XX',
            iso_short_name: 'Custom Country',
            translations: { 'en' => 'Custom Country' }
          )
          expect(ISO3166::Country.translations['XX']).to eq('Custom Country')
        end

        it 'should exclude countries unregistered after the cache was warmed' do
          ISO3166::Data.register(
            alpha2: 'XX',
            iso_short_name: 'Custom Country',
            translations: { 'en' => 'Custom Country' }
          )
          expect(ISO3166::Country.translations).to have_key('XX')
          ISO3166::Data.unregister('XX')
          expect(ISO3166::Country.translations).not_to have_key('XX')
        end

        it 'should show a subclass the countries registered after it warmed the cache' do
          subclass = Class.new(ISO3166::Country)
          expect(subclass.translations).not_to have_key('XX')
          ISO3166::Data.register(
            alpha2: 'XX',
            iso_short_name: 'Custom Country',
            translations: { 'en' => 'Custom Country' }
          )
          expect(subclass.translations['XX']).to eq('Custom Country')
        end

        it 'should show a registered name changed after the cache was warmed' do
          ISO3166::Data.register(alpha2: 'XX', iso_short_name: 'Custom Country', translations: { 'en' => 'Old' })
          expect(ISO3166::Country.translations['XX']).to eq('Old')
          ISO3166::Country['XX'].translations[:en] = 'New'
          expect(ISO3166::Country.translations['XX']).to eq('New')
        end

        it 'should fall back to the short name of a registered country without the locale' do
          ISO3166::Data.register(alpha2: 'XX', iso_short_name: 'Custom Country', translations: { 'en' => 'Custom' })
          expect(ISO3166::Country.translations('pt')['XX']).to eq('Custom Country')
        end

        it 'should leave the strings passed to register unfrozen' do
          short_name = +'Custom Country'
          name = +'Custom'
          ISO3166::Data.register(alpha2: 'XX', iso_short_name: short_name, translations: { 'en' => name })
          ISO3166::Country.translations
          ISO3166::Country.translations('pt')
          expect(name).not_to be_frozen
          expect(short_name).not_to be_frozen
        end
      end
    end
  end

  describe 'countries' do
    it 'should be the same as all' do
      expect(ISO3166::Country.countries).to eq(ISO3166::Country.all)
    end
  end

  describe 'search' do
    it 'should return new country object when a valid alpha2 string is passed' do
      expect(ISO3166::Country.search('US')).to be_a(ISO3166::Country)
    end

    it 'should return nil when an invalid alpha2 string is passed' do
      expect(ISO3166::Country.search('fubar')).to be_nil
    end

    it 'should return new country object when a valid alpha2 symbol is passed' do
      expect(ISO3166::Country.search(:us)).to be_a(ISO3166::Country)
    end

    it 'should return nil when an invalid alpha2 symbol is passed' do
      expect(ISO3166::Country.search(:fubar)).to be_nil
    end
  end

  describe 'languages_official' do
    {
      'AF' => %w[ps uz tk fa], 'AZ' => %w[az], 'CY' => %w[el tr], 'LB' => %w[ar], 'MA' => %w[ar zgh], 'MR' => %w[ar],
      'NA' => %w[en], 'NZ' => %w[en mi], 'PW' => %w[en pau], 'SG' => %w[en ms ta zh], 'TL' => %w[pt tet]
    }.each do |alpha2, languages|
      it "should be #{languages.join(', ')} for #{alpha2}" do
        expect(ISO3166::Country.new(alpha2).languages_official).to eq(languages)
      end
    end
  end

  describe 'start_of_week' do
    it 'should start the week on Sunday in the US territories that CLDR lists with the US' do
      %w[AS GU PR UM VI].each do |alpha2|
        expect(ISO3166::Country.new(alpha2).start_of_week).to eq('sunday'), alpha2
      end
    end

    it 'should start the week on Sunday where both CLDR and glibc do' do
      %w[AG BR BT BW CO DO ET GT HK HN ID JP KE KH KR LA MM MT MX NI PA PE PH PK PY SG SV TH TW VE WS ZA ZW].each do |alpha2|
        expect(ISO3166::Country.new(alpha2).start_of_week).to eq('sunday'), alpha2
      end
    end

    it 'should start the week on Monday in countries that CLDR does not list' do
      %w[AE CN DE FR GB NZ].each do |alpha2|
        expect(ISO3166::Country.new(alpha2).start_of_week).to eq('monday'), alpha2
      end
    end
  end

  describe 'currency' do
    it 'should return an instance of Currency' do
      expect(country.currency).to be_a(Money::Currency)
    end

    it 'should allow access to symbol' do
      expect(country.currency.symbol).to eq('$')
    end

    it 'should return the US dollar for Timor-Leste' do
      expect(ISO3166::Country.new('TL').currency_code).to eq('USD')
    end
  end

  describe 'codes' do
    it 'returns a hash with the data of the country' do
      expect(ISO3166::Country.codes).to be_a Array
      expect(ISO3166::Country.codes.size).to eq(NUM_OF_COUNTRIES)
    end
  end

  describe 'find_all_by' do
    it 'should use the current data for a country registered after a previous search' do
      custom_subdivisions = { 'NS' => { 'name' => 'Newstate', 'translations' => {} } }

      expect(ISO3166::Country.find_all_by(:subdivision_names, 'Newstate')).to be_empty
      ISO3166::Data.register(alpha2: 'US', iso_short_name: 'Custom', subdivisions: custom_subdivisions)
      expect(ISO3166::Country.find_all_by(:subdivision_names, 'Newstate').keys).to eq(['US'])
    end

    it 'should search attributes defined after a previous search' do
      ISO3166::Country.find_all_by(:alpha2, 'US')
      ISO3166::Country.define_method(:reversed_alpha2) { alpha2.reverse }

      expect(ISO3166::Country.find_all_by(:reversed_alpha2, 'SU').keys).to eq(['US'])
    ensure
      ISO3166::Country.remove_method(:reversed_alpha2)
    end

    it 'should not search methods inherited from Object' do
      %i[freeze object_id to_enum].each do |method|
        expect { ISO3166::Country.find_all_by(method, 'x') }.to raise_error(/Invalid attribute name/)
      end
    end

    context 'when searchead attribute equals the given value' do
      let(:spain_data) { ISO3166::Country.find_all_by('alpha2', 'ES') }

      it 'returns a hash with the data of the country' do
        expect(spain_data).to be_a Hash
        expect(spain_data.keys.size).to eq(1)
      end
    end

    context 'when searchead attribute is list and one of its elements equals the given value' do
      let(:spain_data) { ISO3166::Country.find_all_by('languages', 'en') }

      it 'returns a hash with the data of the country' do
        expect(spain_data).to be_a Hash
        expect(spain_data.size).to be > 1
      end
    end

    it 'also finds results if the given values is not upcased/downcased properly' do
      spain_data = ISO3166::Country.find_all_by('alpha2', 'es')
      expect(spain_data).to be_a Hash
      expect(spain_data.keys.size).to eq(1)
    end

    it 'also finds results if the attribute is given as a symbol' do
      spain_data = ISO3166::Country.find_all_by(:alpha2, 'ES')
      expect(spain_data).to be_a Hash
      expect(spain_data.keys.size).to eq(1)
    end

    it 'casts the given value to a string to perform the search' do
      spain_data = ISO3166::Country.find_all_by(:country_code, 34)
      expect(spain_data).to be_a Hash
      expect(spain_data.keys).to eq(['ES'])
    end

    it 'also performs searches with regexps and forces it to ignore case' do
      spain_data = ISO3166::Country.find_all_by(:unofficial_names, /Españ/)
      expect(spain_data).to be_a Hash
      expect(spain_data.keys).to eq(['ES'])
    end

    it 'finds country from a subdivision name' do
      gb_data = ISO3166::Country.find_all_by(:subdivision_names, 'Scotland')
      expect(gb_data).to be_a Hash
      expect(gb_data.keys).to eq(['GB'])
    end

    it 'performs reasonably' do
      start = Time.now
      250.times do
        lookup = ['ZM', 'ZMB', 'Zambia', 'US', 'USA', 'United States'].sample
        case lookup.length
        when 2 then ISO3166::Country.find_all_by(:alpha2, lookup)
        when 3 then ISO3166::Country.find_all_by(:alpha3, lookup)
        else ISO3166::Country.find_all_by(:iso_short_name, lookup)
        end
      end
      expect(Time.now - start).to be < 1
    end
  end

  describe 'conversion methods' do
    describe 'from_alpha2_to_alpha3' do
      subject { ISO3166::Country.from_alpha2_to_alpha3(alpha2) }

      context 'when country exists' do
        let(:alpha2) { 'US' }

        it { is_expected.to eq('USA') }
      end

      context 'when country does not exist' do
        let(:alpha2) { '..' }

        it { is_expected.to be_nil }
      end
    end

    describe 'from_alpha3_to_alpha2' do
      subject { ISO3166::Country.from_alpha3_to_alpha2(alpha3) }

      context 'when country exists' do
        let(:alpha3) { 'USA' }

        it { is_expected.to eq('US') }
      end

      context 'when country does not exist' do
        let(:alpha3) { '...' }

        it { is_expected.to be_nil }
      end
    end
  end

  describe 'hash finder methods' do
    context "when search name in 'iso_short_name'" do
      subject { ISO3166::Country.find_by_iso_short_name('Poland') }
      it 'should return' do
        expect(subject.first).to eq('PL')
      end
    end

    context "when search lowercase name in 'iso_short_name'" do
      subject { ISO3166::Country.find_by_iso_short_name('poland') }
      it 'should return' do
        expect(subject.first).to eq('PL')
      end
    end

    context "when search name with comma in 'iso_short_name'" do
      subject { ISO3166::Country.find_by_iso_short_name(country_name) }

      context 'with Republic of Korea' do
        let(:country_name) { 'Korea (Republic of)' }
        it 'should return' do
          expect(subject.first).to eq('KR')
        end
      end

      context 'with Bolivia' do
        let(:country_name) { 'Bolivia, Plurinational State of' }
        it 'should return' do
          expect(subject.first).to eq('BO')
        end
      end

      context 'with Bonaire' do
        let(:country_name) { 'Bonaire, Sint Eustatius and Saba' }
        it 'should return' do
          expect(subject.first).to eq('BQ')
        end
      end
    end

    context 'when search lowercase multibyte name found' do
      subject { ISO3166::Country.find_country_by_unofficial_names('россия') }

      it 'should be a country instance' do
        expect(subject).to be_a(ISO3166::Country)
        expect(subject.alpha2).to eq('RU')
      end
    end

    context 'when search lowercase multibyte name found' do
      subject { ISO3166::Country.find_country_by_unofficial_names(/россия/) }

      it 'should be a country instance' do
        expect(subject).to be_a(ISO3166::Country)
        expect(subject.alpha2).to eq('RU')
      end
    end

    context 'when accents are not used' do
      subject { ISO3166::Country.find_country_by_unofficial_names('emirats Arabes Unis') }

      it 'should be a country instance' do
        expect(subject).to be_a(ISO3166::Country)
        expect(subject.alpha2).to eq('AE')
      end
    end

    context "when search name in 'unofficial_names'" do
      subject { ISO3166::Country.find_by_unofficial_names('Polonia') }
      it 'should return' do
        expect(subject.first).to eq('PL')
      end
    end

    context "when search name in 'subdivision_names'" do
      subject { ISO3166::Country.find_by_subdivision_names('Scotland') }
      it 'should return' do
        expect(subject.first).to eq('GB')
      end
    end

    context "when search name in 'translated_names'" do
      before do
        ISO3166.configure do |config|
          config.locales = [:bs]
        end
      end
      subject { ISO3166::Country.find_by_translated_names('Poljska') }
      it 'should return' do
        expect(subject.first).to eq('PL')
      end
    end

    context 'when finding by invalid attribute' do
      it 'should raise an error' do
        expect { ISO3166::Country.find_by_invalid('invalid') }.to(
          raise_error(RuntimeError, "Invalid attribute name 'invalid'")
        )
      end
    end

    context 'when using find_all method' do
      let(:list) { ISO3166::Country.find_all_by_currency('USD') }

      it 'should be an Array of Arrays' do
        expect(list).to be_a(Array)
        expect(list.first).to be_a(Array)
      end
    end

    context 'when using find_by method' do
      subject { ISO3166::Country.find_by_alpha3('CAN') }
      it 'should return' do
        expect(subject.length).to eq 2
        expect(subject.first).to be_a(String)
        expect(subject.last).to be_a(Hash)
      end
    end
  end

  describe 'country finder methods' do
    context 'when search name found' do
      let(:uk) { ISO3166::Country.find_country_by_unofficial_names('United Kingdom') }

      it 'should be a country instance' do
        expect(uk).to be_a(ISO3166::Country)
        expect(uk.alpha2).to eq('GB')
      end
    end

    context 'when search lowercase name found' do
      let(:uk) { ISO3166::Country.find_country_by_unofficial_names('united kingdom') }

      it 'should be a country instance' do
        expect(uk).to be_a(ISO3166::Country)
        expect(uk.alpha2).to eq('GB')
      end
    end

    context 'when the search term contains comma' do
      let(:korea) { ISO3166::Country.find_country_by_unofficial_names('Korea, Republic of') }

      it 'should be a country instance' do
        expect(korea).to be_a(ISO3166::Country)
        expect(korea.alpha2).to eq('KR')
      end
    end

    context 'when search translation found' do
      before do
        ISO3166.configure do |config|
          config.locales = [:bs]
        end
      end
      let(:uk) { ISO3166::Country.find_country_by_translated_names('Velika Britanija') }

      it 'should be a country instance' do
        expect(uk).to be_a(ISO3166::Country)
        expect(uk.alpha2).to eq('GB')
      end
    end

    describe '#find_country_by_any_name' do
      context 'when search name found' do
        let(:uk) { ISO3166::Country.find_country_by_any_name('United Kingdom') }

        it 'should be a country instance' do
          expect(uk).to be_a(ISO3166::Country)
          expect(uk.alpha2).to eq('GB')
        end
      end

      context 'when search lowercase name found' do
        let(:uk) { ISO3166::Country.find_country_by_any_name('united kingdom') }

        it 'should be a country instance' do
          expect(uk).to be_a(ISO3166::Country)
          expect(uk.alpha2).to eq('GB')
        end
      end

      context 'when the search term contains comma' do
        let(:korea) { ISO3166::Country.find_country_by_any_name('Korea, Republic of') }

        it 'should be a country instance' do
          expect(korea).to be_a(ISO3166::Country)
          expect(korea.alpha2).to eq('KR')
        end
      end

      context 'when search translation found' do
        before do
          ISO3166.configure do |config|
            config.locales = [:bs]
          end
        end
        let(:uk) { ISO3166::Country.find_country_by_any_name('Velika Britanija') }

        it 'should be a country instance' do
          expect(uk).to be_a(ISO3166::Country)
          expect(uk.alpha2).to eq('GB')
        end
      end

      context 'when the search term differs from a name only in punctuation' do
        it 'should find the country' do
          expect(ISO3166::Country.find_country_by_any_name('Côte d’Ivoire').alpha2).to eq('CI')
          expect(ISO3166::Country.find_country_by_any_name('Timor Leste').alpha2).to eq('TL')
          expect(ISO3166::Country.find_country_by_any_name("Timor\tLeste").alpha2).to eq('TL')
          expect(ISO3166::Country.find_country_by_any_name('Korea,Republic of').alpha2).to eq('KR')
          expect(ISO3166::Country.find_country_by_any_name('Cote d`Ivoire').alpha2).to eq('CI')
        end

        it 'should find the country for a symbol' do
          expect(ISO3166::Country.find_country_by_any_name(:'Timor Leste').alpha2).to eq('TL')
        end

        it 'should ignore punctuation in find_by_any_name, find_all_by, and find_all_countries_by_any_name' do
          expect(ISO3166::Country.find_by_any_name('Timor Leste').first).to eq('TL')
          expect(ISO3166::Country.find_all_by(:any_name, 'Timor Leste').keys).to eq(%w[TL])
          expect(ISO3166::Country.find_all_countries_by_any_name('Timor Leste').map(&:alpha2)).to eq(%w[TL])
        end

        it 'should read punctuation as a word break' do
          expect(ISO3166::Country.find_country_by_any_name('TimorLeste')).to be_nil
        end

        it 'should not ignore punctuation for iso_short_name' do
          expect(ISO3166::Country.find_country_by_iso_short_name('Timor Leste')).to be_nil
        end

        it 'should return nil for a search term with accented letters in another encoding' do
          expect(ISO3166::Country.find_country_by_any_name('Côte d’Ivoire'.b)).to be_nil
          expect(ISO3166::Country.find_country_by_any_name("Côte d'Ivoire".encode('ISO-8859-1'))).to be_nil
        end
      end

      context 'when a translated name differs from the search term only in punctuation' do
        before do
          ISO3166.configure do |config|
            config.locales = [:fr]
          end
        end

        it 'should find the country' do
          expect(ISO3166::Country.find_country_by_any_name('Bosnie Herzegovine').alpha2).to eq('BA')
        end
      end

      context 'when one name matches and another only ignoring punctuation' do
        before do
          ISO3166::Data.register(alpha2: 'XA', iso_short_name: 'Foo-Bar')
          ISO3166::Data.register(alpha2: 'XB', iso_short_name: 'Bazland', unofficial_names: ['Foo Bar'])
        end

        after do
          ISO3166::Data.unregister('XA')
          ISO3166::Data.unregister('XB')
        end

        it 'should find the country whose name matches' do
          expect(ISO3166::Country.find_country_by_any_name('Foo-Bar').alpha2).to eq('XA')
          expect(ISO3166::Country.find_all_countries_by_any_name('Foo-Bar').map(&:alpha2)).to eq(%w[XA])
        end

        it 'should find every country whose name matches ignoring punctuation when none matches without' do
          expect(ISO3166::Country.find_all_countries_by_any_name("foo\u2013bar").map(&:alpha2)).to match_array(%w[XA XB])
        end
      end

      context 'when a name has parentheses with no spaces around them' do
        before do
          ISO3166::Data.register(alpha2: 'XD', iso_short_name: 'Foo(Bar)Baz')
        end

        after do
          ISO3166::Data.unregister('XD')
        end

        it 'should read each parenthesis as a word break' do
          expect(ISO3166::Country.find_country_by_any_name('Foo Bar Baz').alpha2).to eq('XD')
        end
      end

      context 'when a name is only punctuation' do
        before do
          ISO3166::Data.register(alpha2: 'XC', iso_short_name: 'Dashland', unofficial_names: ['-'])
        end

        after do
          ISO3166::Data.unregister('XC')
        end

        it 'should not match it with a search term of only punctuation or spaces' do
          expect(ISO3166::Country.find_country_by_any_name(' ')).to be_nil
          expect(ISO3166::Country.find_country_by_any_name("'")).to be_nil
        end
      end
    end

    context 'sanity check for #771' do
      let(:turkey) { ISO3166::Country.find_country_by_any_name('Turkey') }

      it 'should be a country instance' do
        expect(turkey).to be_a(ISO3166::Country)
        expect(turkey.alpha2).to eq('TR')
      end
    end

    context 'regression test for #746' do
      let(:no_country) { ISO3166::Country.find_country_by_any_name(nil) }

      it 'should not be a country instance' do
        expect(no_country).to_not be_a(ISO3166::Country)
        expect(no_country).to eq nil
      end
    end

    context 'regression test for #912' do
      it 'should return nil and not raise an error when searching with nil' do
        expect(ISO3166::Country[nil]).to be_nil
      end
    end

    context 'regression test for #388/#746/#776' do
      before do
        ISO3166.configure do |config|
          config.locales = %i[af am ar as az be bg bn br bs ca cs cy da de dz el en
                              eo es et eu fa fi fo fr ga gl gu he hi hr hu hy ia id
                              is it ja ka kk km kn ko ku lt lv mi mk ml mn mr ms mt
                              nb ne nl nn oc or pa pl ps pt ro ru rw si sk sl so sq
                              sr sv sw ta te th ti tk tl tr tt ug uk ve vi wa wo xh
                              zh zu]
        end
      end

      let(:no_country) { ISO3166::Country.find_country_by_translated_names(nil) }
      let(:zimbabwe) { ISO3166::Country['ZW'] }

      it 'should not be a country instance' do
        expect(no_country).to_not be_a(ISO3166::Country)
        expect(no_country).to eq nil
      end

      it 'translated_names should not include nil values' do
        expect(zimbabwe.translation('no')).to be_nil
        expect(zimbabwe.translated_names).not_to include(nil)
      end
    end

    context 'when attempting to search by translations hash' do
      let(:uk) { ISO3166::Country.find_country_by_translations({}) }

      it 'should be a country instance' do
        expect { uk }.to raise_error(RuntimeError)
      end
    end

    context 'when search name not found' do
      let(:bogus) { ISO3166::Country.find_country_by_unofficial_names('Does not exist') }

      it 'should be a country instance' do
        expect(bogus).to eq(nil)
      end
    end

    # Spot checks #243
    context 'when search name not found' do
      let(:belgium) { ISO3166::Country.find_country_by_unofficial_names('Belgium') }

      it 'should be a country instance' do
        expect(belgium.alpha2).to eq('BE')
      end
    end

    # Spot checks #240
    context 'when search name not found' do
      let(:canada) { ISO3166::Country.find_country_by_unofficial_names('Canada') }

      it 'should be a country instance' do
        expect(canada.alpha2).to eq('CA')
      end
    end

    # Spot checks #241
    context 'when search name not found' do
      let(:israel) { ISO3166::Country.find_country_by_unofficial_names('Israel') }

      it 'should be a country instance' do
        expect(israel.alpha2).to eq('IL')
      end
    end

    # Spot checks #241
    context 'when search name not found' do
      let(:israel) { ISO3166::Country.find_by_iso_short_name('Israel') }

      it 'should be a country instance' do
        expect(israel[0]).to eq('IL')
      end
    end

    # Spot checks #241
    context 'when search name not found' do
      let(:israel) { ISO3166::Country.find_all_by(:iso_short_name, 'Israel') }

      it 'should be a country instance' do
        expect(israel.size).to eq(1)
        expect(israel.first[0]).to eq('IL')
      end
    end

    context 'when finding by invalid attribute' do
      it 'should raise an error' do
        expect { ISO3166::Country.find_country_by_invalid('invalid') }.to(
          raise_error(RuntimeError, "Invalid attribute name 'invalid'")
        )
      end
    end

    context 'when using find_all method' do
      let(:list) { ISO3166::Country.find_all_countries_by_currency('USD') }

      it 'should be an Array of Country objects' do
        expect(list).to be_a(Array)
        expect(list.first).to be_a(ISO3166::Country)
      end
    end

    context 'when using find_by method' do
      let(:country) { ISO3166::Country.find_country_by_alpha3('CAN') }

      it 'should be a single country object' do
        expect(country).to be_a(ISO3166::Country)
      end
    end

    context 'regressions for #863' do
      context 'method_missing' do
        it 'does not provide a red herring error message' do
          expect { ISO3166::Country.undefined_method }.to raise_error(NoMethodError) do |error|
            expect(error.message).to_not match Regexp.new("undefined method `#{Regexp.escape('[]')}' for nil:NilClass")
          end
        end
        it 'provides the expected error message' do
          expect { ISO3166::Country.undefined }.to raise_error(NoMethodError, /undefined method (`||')undefined'/)
        end
      end
    end
  end

  describe 'finder methods respond_to_missing?' do
    subject { ISO3166::Country.respond_to?(method_name) }

    it 'only includes attributes that can be searched' do
      expect(ISO3166::Country).to respond_to(:find_country_by_any_name)
      expect(ISO3166::Country).not_to respond_to(:find_country_by_freeze)
      expect(ISO3166::Country).not_to respond_to(:find_country_by_translations)
    end

    describe 'find_all_by' do
      context 'find by a valid Country attribute' do
        let(:method_name) { :find_all_by_currency }
        it { is_expected.to be true }
      end

      context 'find by an invalid attribute' do
        let(:method_name) { :find_all_by_invalid }
        it { is_expected.to be false }
      end
    end

    describe 'hash finder methods' do
      context 'find by a valid Country attribute' do
        let(:method_name) { :find_by_iso_short_name }
        it { is_expected.to be true }
      end

      context 'find by an invalid attribute' do
        let(:method_name) { :find_by_invalid }
        it { is_expected.to be false }
      end
    end

    describe 'country finder methods' do
      context 'find country by a valid Country attribute' do
        let(:method_name) { :find_country_by_alpha3 }
        it { is_expected.to be true }
      end

      context 'find by an invalid attribute' do
        let(:method_name) { :find_country_by_invalid }
        it { is_expected.to be false }
      end
    end
  end

  describe 'Norway' do
    let(:norway) { ISO3166::Country.search('NO') }

    it 'should have a currency' do
      expect(norway.currency).to be_a(Money::Currency)
    end
  end

  describe 'Guernsey' do
    let(:guernsey) { ISO3166::Country.search('GG') }

    it 'should have a currency' do
      expect(guernsey.currency.iso_code).to eq('GBP')
    end
  end

  describe 'Languages' do
    let(:german_speaking_countries) { ISO3166::Country.find_all_countries_by_languages('de') }

    it 'should find countries by language' do
      expect(german_speaking_countries.size).to eq(6)
    end
  end

  describe 'in_eu?' do
    let(:netherlands) { ISO3166::Country.search('NL') }

    it 'should return false for countries without eu_member flag' do
      expect(country.in_eu?).to be_falsey
    end

    it 'should return true for countries with eu_member flag set to true' do
      expect(netherlands.in_eu?).to be_truthy
    end
  end

  describe 'in_eea?' do
    let(:netherlands) { ISO3166::Country.search('NL') }

    it 'should return false for countries without eea_member flag' do
      expect(country.in_eea?).to be_falsey
    end

    it 'should return true for countries with eea_member flag set to true' do
      expect(netherlands.in_eea?).to be_truthy
    end
  end

  describe 'gdpr_compliant?' do
    let(:united_kigndom) { ISO3166::Country.search('GB') }
    let(:france) { ISO3166::Country.search('FR') }
    let(:mexico) { ISO3166::Country.search('MX') }

    it 'should return false for countries without eea_member flag' do
      expect(mexico.gdpr_compliant?).to be_falsey
    end

    it 'should return true for countries with eea_member flag set to true' do
      expect(france.gdpr_compliant?).to be_truthy
    end

    it 'should return true for UK' do
      expect(united_kigndom.gdpr_compliant?).to be_truthy
    end
  end

  describe 'in_esm?' do
    let(:netherlands) { ISO3166::Country.search('NL') }
    let(:switzerland) { ISO3166::Country.search('CH') }

    it 'should return false for countries without esm_member or eea_member flag' do
      expect(country.in_esm?).to be_falsey
    end

    it 'should return true for countries with eea_member flag set to true' do
      expect(netherlands.in_esm?).to be_truthy
    end

    it 'should return true for countries with esm_member flag set to true' do
      expect(switzerland.in_esm?).to be_truthy
    end
  end

  describe 'in_eu_vat?' do
    let(:netherlands) { ISO3166::Country.search('NL') }
    let(:guadeloupe) { ISO3166::Country.search('GP') }
    let(:monaco) { ISO3166::Country.search('MC') }

    it 'should return false for countries without euvat_member or eu_member flag' do
      expect(country.in_eu_vat?).to be_falsey
    end

    it 'should return true for countries with eu_member flag set to true' do
      expect(netherlands.in_eu_vat?).to be_truthy
    end

    it 'should return false for countries with euvat_member flag set to false' do
      expect(guadeloupe.in_eu_vat?).to be_falsey
    end

    it 'should return true for countries with euvat_member flag set to true' do
      expect(monaco.in_eu_vat?).to be_truthy
    end
  end

  describe 'in_un?' do
    let(:united_states) { ISO3166::Country.search('US') }
    let(:kiribati) { ISO3166::Country.search('KI') }
    let(:norfolk_island) { ISO3166::Country.search('NF') }

    it 'should return true for countries with un_member flag set to true' do
      expect(united_states.in_un?).to be_truthy
    end

    it 'should return false for countries with un_member flag set to false' do
      expect(norfolk_island.in_un?).to be_falsey
    end
  end

  describe 'in_g7?' do
    it 'should return true for G7 members' do
      expect(ISO3166::Country.search('US').in_g7?).to be_truthy
    end

    it 'should return false for non G7 members' do
      expect(ISO3166::Country.search('BR').in_g7?).to be_falsey
    end
  end

  describe 'in_g20?' do
    it 'should return true for G20 members' do
      expect(ISO3166::Country.search('BR').in_g20?).to be_truthy
    end

    it 'should return false for non G20 members' do
      expect(ISO3166::Country.search('VA').in_g20?).to be_falsey
    end
  end

  describe 'gec' do
    it 'should return the country\'s GEC code' do
      expect(ISO3166::Country.new('NA').gec).to eql 'WA'
    end

    it 'should return nil if the country does not have a GEC code' do
      expect(ISO3166::Country.new('UM').gec).to eql nil
    end
  end

  describe 'to_s' do
    it 'should return the country iso_short_name' do
      expect(ISO3166::Country.new('GB').to_s).to eq('United Kingdom of Great Britain and Northern Ireland')
    end
  end

  describe 'VAT rates' do
    let(:belgium) { ISO3166::Country.search('BE') }

    it 'should not return a vat_rate for countries without federal VAT' do
      expect(country.vat_rates).to eq(nil)
    end

    it 'should contain all keys for vat_rates' do
      expect(belgium.vat_rates).to be_a(Hash)
      expect(belgium.vat_rates.keys).to eq(%w[standard reduced super_reduced parking])
    end

    it 'should return an array of reduced vat rates' do
      expect(belgium.vat_rates['reduced']).to be_an(Array)
      expect(belgium.vat_rates['reduced']).to eq([6, 12])
    end
  end

  describe 'ISO3166::Country()' do
    it 'should return same object if instance of ISO3166::Country given' do
      expect(ISO3166::Country(country)).to eq country
    end

    it 'should return country if instance of String given' do
      expect(ISO3166::Country('us')).to eq country
    end

    it 'should return country if not convertible input given' do
      expect do
        ISO3166::Country(42)
      end.to raise_error(TypeError, /can't convert ([A-Za-z]+) into ISO3166::Country/)
    end
  end

  describe 'Searching by Nationality' do
     it 'should return Italy for Italian' do
      expect(ISO3166::Country.find_country_by_nationality('Italian').alpha2).to eq 'IT'
    end
    it 'should return Pakistan for Pakistani' do
      expect(ISO3166::Country.find_country_by_nationality('Pakistani').alpha2).to eq 'PK'
    end
    it 'should return United States for American' do
      expect(ISO3166::Country.find_country_by_nationality('American').alpha2).to eq 'US'
    end
  end

  describe 'Added country names to search by' do
    it 'should return country code for Democratic Republic of the Congo' do
      expect(ISO3166::Country.find_country_by_unofficial_names('Democratic Republic of the Congo').alpha2).to eq 'CD'
    end
    it 'should return country code for Ivory Coast' do
      expect(ISO3166::Country.find_country_by_unofficial_names('Ivory Coast').alpha2).to eq 'CI'
    end
    it 'should return Pakistan code for Guinea Bissau' do
      expect(ISO3166::Country.find_country_by_unofficial_names('Guinea Bissau').alpha2).to eq 'GW'
    end
    it 'should return Pakistan code for St Kitts and Nevis' do
      expect(ISO3166::Country.find_country_by_unofficial_names('St Kitts and Nevis').alpha2).to eq 'KN'
    end
    it 'should return Pakistan code for St Lucia' do
      expect(ISO3166::Country.find_country_by_unofficial_names('St Lucia').alpha2).to eq 'LC'
      expect(ISO3166::Country.find_country_by_unofficial_names('St. Lucia').alpha2).to eq 'LC'
    end
    it 'should return Pakistan code for Turks and Caicos' do
      expect(ISO3166::Country.find_country_by_unofficial_names('Turks and Caicos').alpha2).to eq 'TC'
    end
    it 'should return Pakistan code for St Vincent Grenadines' do
      expect(ISO3166::Country.find_country_by_unofficial_names('St Vincent Grenadines').alpha2).to eq 'VC'
      expect(ISO3166::Country.find_country_by_unofficial_names('St. Vincent Grenadines').alpha2).to eq 'VC'
    end
    it 'should return country code for Palestinian Authority' do
      expect(ISO3166::Country.find_country_by_unofficial_names('Palestinian Authority').alpha2).to eq 'PS'
    end
  end

  describe 'Emoji' do
    it 'has an emoji flag' do
      expect(country.emoji_flag).to eq '🇺🇸'
    end
  end

  describe '#un_locode' do
    let(:countries) { ISO3166::Country.all }

    it 'should have two letter un_locode for each country' do
      expect(countries.all? { |country| !country.un_locode.nil? }).to be
      expect(countries.all? { |country| country.un_locode.length == 2 }).to be
    end
  end

  describe '.pluck' do
    let(:args) { [] }

    subject { ISO3166::Country.pluck(*args) }

    it 'returns empty arrays' do
      expect(subject.first).to be_empty
      expect(subject.last).to be_empty
    end

    context 'when asking for alpha2, alpha3 and iso_short_name' do
      let(:args) { %i[alpha2 alpha3 iso_short_name] }

      it 'returns the correct values' do
        expect(subject.first).to eq(%w[AD AND Andorra])
        expect(subject.last).to eq(%w[ZW ZWE Zimbabwe])
      end
    end

    context 'with invalid attributes' do
      let(:args) { %i[alpha2 bad_attribute] }

      it 'should raise an error' do
        expect { subject }.to(
          raise_error(KeyError, 'key not found: "bad_attribute"')
        )
      end
    end

    context 'with attributes that may be empty' do
      # https://github.com/countries/countries/issues/925
      let(:args) { %i[region languages_spoken] }


      it 'returns the correct values' do
        expect(subject.first).to eq(["Europe", ["ca"]])
        expect(subject.last).to eq(["Africa", ["en", "sn", "nd"]])
      end
    end
  end

  describe 'find_subdivision_by_name' do
    let(:italy) { ISO3166::Country.new('IT') }
    let(:napoli) { italy.subdivisions['NA'] }

    before do
      ISO3166.configuration.locales = %i[pt en]
      ISO3166::Data.reset
    end

    it 'should find a subdivision using the official name' do
      expect(ISO3166::Country.new('IT').find_subdivision_by_name('Napoli')).to eq napoli
    end

    it 'should find a subdivision using the code' do
      expect(ISO3166::Country.new('IT').find_subdivision_by_name('NA')).to eq napoli
    end

    it 'should find a subdivision using a translated name' do
      expect(ISO3166::Country.new('IT').find_subdivision_by_name('Nápoles')).to eq napoli
    end

    it 'should prioritize state over district' do
      country = ISO3166::Country.new('US')
      expect(country.find_subdivision_by_name('Washington').code).to eq 'WA'
      code = country.find_subdivision_by_name('Washington DC').code
      expect(code).to eq 'DC'
      expect(country.find_subdivision_by_name('District of Columbia').code).to eq 'DC'
    end
  end

  describe 'find_subdivision_by_any_name' do
    let(:united_states) { ISO3166::Country.new('US') }
    let(:canada) { ISO3166::Country.new('CA') }

    before do
      ISO3166.configuration.locales = %i[af en]
      ISO3166::Data.reset
    end

    it 'should find a subdivision using the code, the official name, or a translated name' do
      expect(united_states.find_subdivision_by_any_name('IL').code).to eq 'IL'
      expect(united_states.find_subdivision_by_any_name('Illinois').code).to eq 'IL'
      expect(ISO3166::Country.new('IT').find_subdivision_by_any_name('Naples').code).to eq 'NA'
    end

    it 'should ignore case and accents' do
      expect(united_states.find_subdivision_by_any_name('illinois').code).to eq 'IL'
      expect(ISO3166::Country.new('ES').find_subdivision_by_any_name('Andalucia').code).to eq 'AN'
      expect(canada.find_subdivision_by_any_name('Québec').code).to eq 'QC'
    end

    it 'should ignore case and accents in a translated name' do
      italy = ISO3166::Country.new('IT')
      expect(italy.find_subdivision_by_any_name('tuscany').code).to eq '52'
      expect(italy.find_subdivision_by_any_name('Ligurie').code).to eq '42'
    end

    it 'should find a subdivision using an unofficial name' do
      expect(canada.find_subdivision_by_any_name('Yukon Territory').code).to eq 'YT'
      expect(canada.find_subdivision_by_any_name('colombie-britannique').code).to eq 'BC'
      expect(ISO3166::Country.new('KR').find_subdivision_by_any_name("Gang'weondo [Kang-won-do]").code).to eq '42'
      expect(ISO3166::Country.new('ES').find_subdivision_by_any_name('Logrono').code).to eq 'LO'
    end

    it 'should return what find_subdivision_by_name finds when ignoring case and accents would find another subdivision' do
      azerbaijan = ISO3166::Country.new('AZ')
      expect(azerbaijan.find_subdivision_by_any_name('Lankaran').code).to eq 'LA'
      expect(azerbaijan.find_subdivision_by_any_name('lankaran').code).to eq 'LAN'
    end

    it 'should prefer an official or translated name to an unofficial name' do
      expect(ISO3166::Country.new('ES').find_subdivision_by_any_name('la rioja').code).to eq 'RI'
    end

    it 'should prioritize state over district' do
      expect(united_states.find_subdivision_by_any_name('washington').code).to eq 'WA'
    end

    it 'should return nil when no name matches' do
      expect(united_states.find_subdivision_by_any_name('Atlantis')).to be_nil
      expect(united_states.find_subdivision_by_any_name(nil)).to be_nil
    end

    it 'should ignore punctuation' do
      expect(canada.find_subdivision_by_any_name('terre neuve').code).to eq 'NL'
      expect(canada.find_subdivision_by_any_name('Colombie Britannique').code).to eq 'BC'
      expect(canada.find_subdivision_by_any_name('Brits Columbie').code).to eq 'BC'
    end

    it 'should return nil for a search term with accented letters in another encoding' do
      expect(canada.find_subdivision_by_any_name('Québec'.encode('ISO-8859-1'))).to be_nil
    end

    context 'with custom subdivision data' do
      let(:testland) { ISO3166::Country.new('XY') }

      before do
        ISO3166::Data.register(
          alpha2: 'XY',
          iso_short_name: 'Testland',
          subdivisions: {
            'AA' => { code: 'AA', name: 'Gamma', type: 'region', translations: { en: nil }, unofficial_names: 'Gamma-Land' },
            'BB' => { code: 'BB', name: 'Delta', type: 'district', translations: {}, unofficial_names: ['Old Town'] },
            'CC' => { code: 'CC', name: 'Epsilon', type: 'region', translations: {}, unofficial_names: ['Old Town'] }
          }
        )
      end

      after do
        ISO3166::Data.unregister('XY')
      end

      it 'should accept unofficial names given as a single string' do
        expect(testland.find_subdivision_by_any_name('gamma-land').code).to eq 'AA'
      end

      it 'should prioritize by type among unofficial names' do
        expect(testland.find_subdivision_by_any_name('old town').code).to eq 'CC'
        expect(testland.find_subdivision_by_any_name('old-town').code).to eq 'CC'
      end

      it 'should not match a missing name with an empty search term' do
        expect(testland.find_subdivision_by_any_name('')).to be_nil
      end

      it 'should not match a missing name with a search term of only punctuation' do
        expect(testland.find_subdivision_by_any_name('-')).to be_nil
      end
    end

    context 'when names differ only in punctuation' do
      let(:testland) { ISO3166::Country.new('XX') }

      before do
        ISO3166::Data.register(
          alpha2: 'XX',
          iso_short_name: 'Testland',
          subdivisions: {
            'AA' => { code: 'AA', name: 'Le Port', type: 'district', translations: {} },
            'BB' => { code: 'BB', name: 'Saint-Denis', type: 'region', translations: {} },
            'CC' => { code: 'CC', name: 'Saint-Pierre', type: 'district', translations: {}, unofficial_names: ['Saint.Denis'] },
            'DD' => { code: 'DD', name: 'Saint Denis', type: 'district', translations: {} },
            'EE' => { code: 'EE', name: 'Saint-Paul', type: 'region', translations: {}, unofficial_names: ['Le-Port'] }
          }
        )
      end

      after do
        ISO3166::Data.unregister('XX')
      end

      it 'should prefer a name that matches ignoring case and accents' do
        expect(testland.find_subdivision_by_any_name('SAINT-DENIS').code).to eq 'BB'
      end

      it 'should prefer an unofficial name that matches ignoring case and accents' do
        expect(testland.find_subdivision_by_any_name('LE-PORT').code).to eq 'EE'
      end

      it 'should prefer a name to an unofficial name, then prioritize by type' do
        expect(testland.find_subdivision_by_any_name("saint\u2013denis").code).to eq 'DD'
      end
    end
  end

  describe 'collect_countries_with' do
    let(:italy) { ISO3166::Country.new('IT') }
    let(:vatican) { ISO3166::Country.new('VA') }
    let(:san_marino) { ISO3166::Country.new('SM') }
    let(:switzerland) { ISO3166::Country.new('CH') }
    let(:seychelles) { ISO3166::Country.new('SC') }

    it 'defaults to querying alpha2 and returning the countries' do
      expect(ISO3166::Country.collect_countries_with('IT')).to eq [italy]
    end

    it 'allows querying by other attributes' do
      expect(ISO3166::Country.collect_countries_with('🇸🇨', :emoji_flag)).to eq [seychelles]
      expect(ISO3166::Country.collect_countries_with('it',
                                                     :languages_spoken)).to eq [switzerland, italy, san_marino, vatican]
    end

    it 'allows applying a method to the result set' do
      expect(ISO3166::Country.collect_countries_with('Caribbean', :subregion,
                                                     :languages_spoken).flatten.uniq).to eq %w[en nl fr es ht]
    end
  end

  describe 'collect_likely_countries_by_subdivision_name' do
    let(:costa_rica) { ISO3166::Country.new('CR') }
    let(:uruguay) { ISO3166::Country.new('UY') }

    it 'defaults to returning the countries' do
      expect(ISO3166::Country.collect_likely_countries_by_subdivision_name('San José')).to eq [costa_rica, uruguay]
    end

    it 'allows applying a method to the result set' do
      expect(ISO3166::Country.collect_likely_countries_by_subdivision_name('San José',
                                                                           :iso_short_name)).to eq ['Costa Rica',
                                                                                                    'Uruguay']
    end
  end

  describe '#pluck support' do
    require 'active_support/core_ext/enumerable'

    it 'supports plucking attributes on an array of countries' do
      array = [ISO3166::Country['US'], ISO3166::Country['FR']]

      expect(array.pluck(:iso_short_name)).to eq ['United States of America', 'France']
      expect(array.pluck(:alpha2, :alpha3)).to eq [%w[US USA], %w[FR FRA]]
    end

    it 'supports plucking methods on an array of countries' do
      array = [ISO3166::Country['US'], ISO3166::Country['FR']]

      expect(array.pluck(:in_eu?)).to eq [false, true]
      expect(array.pluck(:in_eu?, :in_eea?)).to eq [[false, false], [true, true]]
    end

    it 'supports plucking a mix of attributes and methods on an array of countries' do
      array = [ISO3166::Country['US'], ISO3166::Country['FR']]

      expect(array.pluck(:alpha2, :in_eu?)).to eq [['US', false], ['FR', true]]
      expect(array.pluck(:in_eea?, :iso_short_name)).to eq [[false, 'United States of America'], [true, 'France']]
    end
  end
end
