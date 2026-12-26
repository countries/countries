# frozen_string_literal: true

describe 'Accessing ISO3166::Country instances data in multiple threads' do
  before do
    if Thread.respond_to?(:report_on_exception)
      @report_on_exception_value = Thread.report_on_exception
      Thread.report_on_exception = false
    end

    ISO3166::Data.reset
  end

  def create_countries_threaded
    nthreads = 100
    threads = []

    alpha2_codes = %w[us es nl ca de fr mx ru ch jp]

    nthreads.times do |_i|
      threads << Thread.new do
        alpha2_codes.each do |a2|
          country = ISO3166::Country[a2]
          # This will fail if data['translations'] has been
          # left nil due to a race condition
          country.translation
        end
      end
    end
    threads.map(&:join)
  end

  it "doesn't raise any exceptions" do
    expect { create_countries_threaded }.to_not raise_error
  end

  it 'keeps the translations when another thread loads the data first' do
    interrupted = false
    # Let another thread load everything as soon as this one first releases the lock
    allow(ISO3166::Data).to receive(:synchronized).and_wrap_original do |synchronized, &block|
      result = synchronized.call(&block)
      unless interrupted
        interrupted = true
        Thread.new { ISO3166::Country['US'] }.join
      end
      result
    end

    expect(ISO3166::Country['US'].translations).to_not be_nil
  end

  def registry_codes
    %i[@cache @registered_data].map { |name| ISO3166::Data.instance_variable_get(name).keys }
  end

  # Whether the block, run in another thread, neither finishes nor changes the data until this thread releases the lock
  def waits_for_lock?(&block)
    thread = nil
    waiting = ISO3166::Data.send(:synchronized) do
      codes = registry_codes
      thread = Thread.new(&block)
      thread.join(0.2).nil? && registry_codes == codes
    end
    thread.join
    waiting
  end

  it 'waits for the lock to register and unregister countries' do
    ISO3166::Data.cache

    expect(waits_for_lock? { ISO3166::Data.register(alpha2: 'XX', iso_short_name: 'Custom') }).to be true
    expect(ISO3166::Country['XX'].iso_short_name).to eq 'Custom'
    expect(waits_for_lock? { ISO3166::Data.unregister('XX') }).to be true
    expect(ISO3166::Country['XX']).to be_nil
  end

  it 'keeps the built-in countries when the data is reset while a country is registered' do
    ISO3166::Data.cache
    allow(ISO3166::Data).to receive(:deep_stringify_keys).and_wrap_original do |original, *args|
      ISO3166::Data.reset
      original.call(*args)
    end

    ISO3166::Data.register(alpha2: 'XX', iso_short_name: 'Custom')

    expect(ISO3166::Country.codes).to include('US', 'XX')
  end

  it 'returns translations when a built-in country is unregistered meanwhile' do
    allow(ISO3166::Data).to receive(:loaded_codes).and_wrap_original do |original|
      ISO3166::Data.unregister('US')
      original.call
    end

    expect(ISO3166::Country.translations('fr')).to include('FR' => 'France')
  end

  after do
    ISO3166::Data.reset

    if Thread.respond_to?(:report_on_exception)
      Thread.report_on_exception = @report_on_exception_value
    end
  end
end
