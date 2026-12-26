# frozen_string_literal: true

require 'open3'
require 'rbconfig'

describe 'ISO3166 in a non-main Ractor' do
  around do |example|
    experimental = Warning[:experimental]
    Warning[:experimental] = false
    example.run
  ensure
    Warning[:experimental] = experimental
  end

  before do
    skip 'needs Ruby 4.0 (Ractor::Port)' unless defined?(Ractor::Port)
    ISO3166::Data.reset
  end

  after { ISO3166::Data.reset }

  # Runs +script+ in a fresh process (the snapshot freezes the data) that reports coverage into this run.
  def run_script(script, before: '')
    prelude = <<~RUBY
      require 'simplecov'
      SimpleCov.command_name "ractor_spec_\#{Process.pid}"
      SimpleCov.formatter = Class.new { def format(*) = nil }
      SimpleCov.start { add_filter '/spec/' }
      #{before}
      require 'countries'
    RUBY
    output, error, status = Open3.capture3(RbConfig.ruby, '-Ilib', '-e', "#{prelude}\n#{script}")
    expect(status).to be_success, error
    output
  end

  def in_ractor(*args, &)
    Ractor.new(*args, &).value
  end

  context 'with its own copy of the data' do
    it 'finds countries by code' do
      expect(in_ractor { ISO3166::Country['US'].alpha3 }).to eq('USA')
      expect(in_ractor { ISO3166::Country.new('us').iso_short_name }).to eq('United States of America')
      expect(in_ractor { ISO3166::Country['XX'] }).to be_nil
    end

    it 'finds countries by attribute' do
      expect(in_ractor { ISO3166::Country.find_country_by_alpha3('DEU').alpha2 }).to eq('DE')
      expect(in_ractor { ISO3166::Country.find_all_by(:currency_code, 'EUR').size }).to be > 30
    end

    # Unaccent keeps its ACCENTMAP unfrozen, so searching names with accents needs it frozen in main first.
    it 'finds countries by name once Unaccent::ACCENTMAP is shareable' do
      Ractor.make_shareable(Unaccent::ACCENTMAP)

      expect(in_ractor { ISO3166::Country.find_country_by_iso_short_name('Germany').alpha2 }).to eq('DE')
    end

    it 'lists countries and translations' do
      expect(in_ractor { ISO3166::Country.all.size }).to eq(ISO3166::Country.all.size)
      expect(in_ractor { ISO3166::Country['US'].translation('en') }).to eq('United States')
      expect(in_ractor { ISO3166::Country['FR'].local_names }).to eq(['France'])
      expect(in_ractor { ISO3166::Country['US'].common_name }).to eq('United States')
    end

    it 'loads subdivisions' do
      expect(in_ractor { ISO3166::Country['US'].find_subdivision_by_name('California').name }).to eq('California')
    end

    it 'does not share registrations with the main Ractor' do
      ISO3166::Data.register(alpha2: 'XX', iso_short_name: 'Custom')

      expect(in_ractor { ISO3166::Country['XX'] }).to be_nil
      expect(in_ractor do
        ISO3166::Data.register(alpha2: 'YY', iso_short_name: 'Other')
        ISO3166::Country['YY'].iso_short_name
      end).to eq('Other')
      expect(ISO3166::Country['YY']).to be_nil
    end
  end

  # Coverage is not collected inside non-main Ractors, so the same code runs here with the main check stubbed.
  context 'with the per-Ractor class caches used from the main Ractor' do
    before { allow(ISO3166).to receive(:main_ractor?).and_return(false) }

    it 'finds and caches countries' do
      expect(ISO3166::Country.find_country_by_alpha3('DEU').alpha2).to eq('DE')
      expect(ISO3166::Country.find_all_by(:alpha3, 'FRA').size).to eq(1)
    end

    it 'resets the instance cache' do
      ISO3166::Country.find_country_by_alpha3('DEU')

      expect { ISO3166::Country.reset_country_cache }.to change { ISO3166.class_local(ISO3166::Country).instance_cache.size }.to(0)
    end
  end

  context 'with the main Ractor and no snapshot' do
    it 'registers and unregisters countries' do
      ISO3166::Data.register(alpha2: 'XX', iso_short_name: 'Custom')
      expect(ISO3166::Country['XX'].iso_short_name).to eq('Custom')

      ISO3166::Data.unregister('XX')
      expect(ISO3166::Country['XX']).to be_nil
    end

    it 'changes locales' do
      ISO3166.configuration.locales = %i[en fr]
      expect(ISO3166::Country['FR'].translation('fr')).to eq('France')
    end
  end

  context 'with make_ractor_shareable!' do
    let(:snapshot_script) do
      <<~RUBY
        Warning[:experimental] = false
        ISO3166::Data.register(alpha2: 'XX', iso_short_name: 'Custom', translations: { en: 'Custom' })
        ISO3166.configuration.locales = %i[en fr]
        ISO3166.make_ractor_shareable!
        #{body}
      RUBY
    end

    let(:body) { '' }

    context 'when a Ractor reads the snapshot' do
      let(:body) do
        <<~RUBY
          puts Ractor.new { ISO3166::Country['XX'].iso_short_name }.value
          puts Ractor.new { ISO3166::Country['FR'].translation('fr') }.value
          puts Ractor.new { ISO3166::Country['US'].subdivisions.size }.value
          puts Ractor.new { ISO3166.configuration.locales.inspect }.value
          puts Ractor.shareable?(ISO3166::Country['FR'].data)
        RUBY
      end

      it 'sees what was registered before the snapshot' do
        expect(run_script(snapshot_script).lines.map(&:chomp)).to eq(['Custom', 'France', '57', '[:en, :fr]', 'true'])
      end
    end

    context 'when data changes after the snapshot' do
      let(:body) do
        <<~RUBY
          [
            -> { ISO3166::Data.register(alpha2: 'YY') },
            -> { ISO3166::Data.unregister('XX') },
            -> { ISO3166::Data.reset },
            -> { ISO3166.reset },
            -> { ISO3166.configuration.locales = %i[de] },
            -> { ISO3166.configuration = ISO3166::Configuration.new },
            -> { Ractor.new { ISO3166::Data.register(alpha2: 'YY') }.value }
          ].each do |change|
            change.call
          rescue FrozenError, Ractor::RemoteError => e
            puts (e.cause || e).class
          end
          puts ISO3166::Country['FR'].local_names.inspect
          puts ISO3166.configuration.locales.inspect
        RUBY
      end

      it 'raises FrozenError and keeps main lookups working' do
        lines = run_script(snapshot_script).lines.map(&:chomp)
        expect(lines).to eq((['FrozenError'] * 7) + ['["France"]', '[:en, :fr]'])
      end
    end

    it 'builds a state from the snapshot' do
      script = "#{snapshot_script}\nstate = ISO3166::SnapshotMethods::State.build(ISO3166::Data.instance_variable_get(:@snapshot))\n" \
               'puts state.shared, state.cache.key?("XX")'

      expect(run_script(script).lines.last(2).map(&:chomp)).to eq(%w[true true])
    end

    it 'rejects a retained configuration with other locales after the snapshot' do
      script = <<~RUBY
        Warning[:experimental] = false
        retained = ISO3166::Configuration.new
        retained.locales = %i[de]
        ISO3166.make_ractor_shareable!
        begin
          ISO3166.configuration = retained
        rescue FrozenError
          puts :rejected
        end
        puts ISO3166::Country['US'].translation('en')
      RUBY

      expect(run_script(script).lines.map(&:chomp)).to eq(['rejected', 'United States'])
    end

    it 'gives a worker that read data before the snapshot its own locales' do
      script = <<~RUBY
        Warning[:experimental] = false
        ISO3166.configuration.locales = %i[en]
        ready = Ractor::Port.new
        worker = Ractor.new(ready) do |port|
          ISO3166::Data.codes
          port << :ready
          Ractor.receive
          [ISO3166.configuration.loaded_locales, ISO3166::Country['US'].translation('en')]
        end
        ready.receive
        ISO3166.make_ractor_shareable!
        worker.send(:go)
        puts worker.value.inspect
      RUBY

      expect(run_script(script).chomp).to eq('[[:en], "United States"]')
    end

    it 'keeps the live data usable when the snapshot cannot be made shareable' do
      script = <<~RUBY
        Warning[:experimental] = false
        ISO3166::Data.register(alpha2: 'XX', iso_short_name: 'Custom', custom: proc {})
        begin
          ISO3166.make_ractor_shareable!
        rescue TypeError
          puts :raised
        end
        puts ISO3166::Data.shared?
        ISO3166::Data.unregister('XX')
        puts ISO3166::Country['XX'].inspect
      RUBY

      expect(run_script(script).lines.map(&:chomp)).to eq(%w[raised false nil])
    end

    it 'is idempotent' do
      expect(run_script("#{snapshot_script}\nISO3166.make_ractor_shareable!\nputs :ok")).to eq("ok\n")
    end
  end

  context 'without Ractor.store_if_absent' do
    let(:script) do
      <<~RUBY
        puts ISO3166::RACTOR_AWARE
        puts ISO3166::Country['US'].alpha3
        puts ISO3166.configuration.locales.inspect
        puts ISO3166::Data.shareable?(1) rescue puts ISO3166.shareable([+'a']).frozen?
        begin
          ISO3166.make_ractor_shareable!
        rescue RuntimeError => e
          puts e.message
        end
      RUBY
    end

    it 'keeps a single copy and refuses make_ractor_shareable!' do
      output = run_script(script, before: 'Ractor.singleton_class.send(:undef_method, :store_if_absent) if defined?(Ractor)')

      expect(output.lines.map(&:chomp)).to eq(['false', 'USA', '[:en]', 'true',
                                               'make_shareable! requires Ruby 3.4 or newer'])
    end
  end
end
