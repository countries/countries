# frozen_string_literal: true

require 'spec_helper'
require 'yaml'

# Integrity checks over the geo data in lib/countries/data/**/*.yaml.
#
# These read the YAML source directly rather than going through ISO3166::Country.
# The YAML is the source of truth, and subdivision data never enters the JSON
# cache at all (see AGENTS.md, "Data flow").
module GeoData
  ROOT = File.expand_path('../lib/countries/data', __dir__)
  BOX_KEYS = %w[min_latitude min_longitude max_latitude max_longitude].freeze

  # Subdivisions whose point legitimately falls outside the parent country's
  # bounding box. Mostly overseas territories, where the country box describes
  # the mainland only.
  OUTSIDE_PARENT_BOX = {
    'FI-01' => 'Åland lies west of the Finland mainland box',
    'FR-971' => 'Guadeloupe, overseas department',
    'FR-974' => 'La Réunion, overseas department',
    'FR-976' => 'Mayotte, overseas department',
    'FR-BL' => 'Saint-Barthélemy, overseas collectivity',
    'FR-NC' => 'Nouvelle-Calédonie, sui generis collectivity',
    'GB-IOS' => 'Isles of Scilly, south-west of the GB box',
    'MA-AOU' => 'Aousserd, Western Sahara; the MA country box excludes EH',
    'MA-LAA' => 'Laâyoune, Western Sahara; the MA country box excludes EH',
    'MA-OUD' => 'Oued ed Dahab, Western Sahara; the MA country box excludes EH',
    'RS-27' => 'Prizren; the RS country box excludes Kosovo',
    'UM-76' => 'Navassa Island',
    'US-AS' => 'American Samoa',
    'US-GU' => 'Guam',
    'US-MP' => 'Northern Mariana Islands',
    'US-PR' => 'Puerto Rico',
    'US-UM' => 'United States Minor Outlying Islands',
    'US-VI' => 'Virgin Islands, U.S.'
  }.freeze

  # Known-bad records awaiting correction, each with a reason. Currently empty:
  # the 12 mis-hits this check originally found have all been fixed. Kept as the
  # mechanism for future finds — a list that should only ever shrink.
  PENDING_FIX = {}.freeze

  # Subdivisions sharing their parent country's exact point.
  SHARES_COUNTRY_POINT = {
    'BQ-BO' => 'legitimate: Bonaire is effectively the whole of BQ',
    'UM-79' => 'legitimate: the UM country record itself uses Wake Island'
  }.freeze

  module_function

  # A bounding box may legitimately span the antimeridian, in which case
  # min_longitude > max_longitude and a naive comparison is a false negative.
  def longitude_within?(lon, min, max)
    min <= max ? lon.between?(min, max) : (lon >= min || lon <= max)
  end

  def countries
    @countries ||= Dir[File.join(ROOT, 'countries', '*.yaml')].to_h do |file|
      data = YAML.load_file(file).values.first
      [data['alpha2'], data['geo'] || {}]
    end
  end

  def subdivisions
    @subdivisions ||= Dir[File.join(ROOT, 'subdivisions', '*.yaml')].flat_map do |file|
      alpha2 = File.basename(file, '.yaml')
      YAML.load_file(file).map do |code, record|
        { code: "#{alpha2}-#{code}", alpha2: alpha2, geo: record['geo'] || {} }
      end
    end
  end

  def located
    @located ||= subdivisions.select { |sub| sub[:geo]['latitude'] && sub[:geo]['longitude'] }
  end

  def boxed
    @boxed ||= located.select { |sub| BOX_KEYS.all? { |key| sub[:geo][key] } }
  end
end

RSpec.describe 'geo data integrity' do
  describe 'subdivision points' do
    it 'declare both latitude and longitude, or neither' do
      offenders = GeoData.subdivisions.select do |sub|
        sub[:geo]['latitude'].nil? ^ sub[:geo]['longitude'].nil?
      end
      expect(offenders.map { |sub| sub[:code] }).to be_empty
    end

    it 'fall within valid coordinate ranges' do
      offenders = GeoData.located.reject do |sub|
        sub[:geo]['latitude'].to_f.between?(-90, 90) &&
          sub[:geo]['longitude'].to_f.between?(-180, 180)
      end
      expect(offenders.map { |sub| sub[:code] }).to be_empty
    end

    it 'do not silently duplicate their parent country point' do
      offenders = GeoData.located.select do |sub|
        country = GeoData.countries[sub[:alpha2]]
        next false unless country&.dig('latitude')

        sub[:geo]['latitude'].to_f == country['latitude'].to_f &&
          sub[:geo]['longitude'].to_f == country['longitude'].to_f
      end
      expect(offenders.map { |sub| sub[:code] } - GeoData::SHARES_COUNTRY_POINT.keys).to be_empty
    end

    it 'fall within their parent country bounds' do
      allowed = GeoData::OUTSIDE_PARENT_BOX.keys + GeoData::PENDING_FIX.keys
      offenders = GeoData.located.reject do |sub|
        country = GeoData.countries[sub[:alpha2]]
        next true unless country&.dig('min_latitude')

        sub[:geo]['latitude'].to_f.between?(country['min_latitude'].to_f, country['max_latitude'].to_f) &&
          GeoData.longitude_within?(sub[:geo]['longitude'].to_f,
                                    country['min_longitude'].to_f, country['max_longitude'].to_f)
      end
      expect(offenders.map { |sub| sub[:code] } - allowed).to be_empty
    end
  end

  describe 'subdivision bounding boxes' do
    it 'declare all four corners, or none' do
      offenders = GeoData.subdivisions.select do |sub|
        present = GeoData::BOX_KEYS.count { |key| sub[:geo][key] }
        present.positive? && present < GeoData::BOX_KEYS.size
      end
      expect(offenders.map { |sub| sub[:code] }).to be_empty
    end

    it 'are not inverted on latitude' do
      offenders = GeoData.boxed.select do |sub|
        sub[:geo]['min_latitude'].to_f > sub[:geo]['max_latitude'].to_f
      end
      expect(offenders.map { |sub| sub[:code] }).to be_empty
    end

    it 'are not degenerate' do
      offenders = GeoData.boxed.select do |sub|
        height = (sub[:geo]['max_latitude'].to_f - sub[:geo]['min_latitude'].to_f).abs
        width = (sub[:geo]['max_longitude'].to_f - sub[:geo]['min_longitude'].to_f).abs
        height.zero? || width.zero? || (height < 0.001 && width < 0.001)
      end
      expect(offenders.map { |sub| sub[:code] }).to be_empty
    end

    it 'contain their own point' do
      offenders = GeoData.boxed.reject do |sub|
        geo = sub[:geo]
        geo['latitude'].to_f.between?(geo['min_latitude'].to_f, geo['max_latitude'].to_f) &&
          GeoData.longitude_within?(geo['longitude'].to_f,
                                    geo['min_longitude'].to_f, geo['max_longitude'].to_f)
      end
      expect(offenders.map { |sub| sub[:code] }).to be_empty
    end

    # Towns far from the provincial capital, which a box around the main city misses.
    {
      'IT-CA' => ['Pula', 39.01, 9.0],
      'IT-MI' => ['San Colombano al Lambro', 45.18, 9.49],
      'IT-NA' => ['Anacapri', 40.55, 14.22],
      'IT-SO' => ['Livigno', 46.54, 10.14]
    }.each do |code, (town, latitude, longitude)|
      it "cover the whole province, not just the main city (#{town} in #{code})" do
        geo = GeoData.boxed.find { |sub| sub[:code] == code }[:geo]

        expect(latitude).to be_between(geo['min_latitude'], geo['max_latitude'])
        expect(longitude).to be_between(geo['min_longitude'], geo['max_longitude'])
      end
    end
  end
end
