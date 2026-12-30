# frozen_string_literal: true

describe ISO3166::Translations do
  subject(:translations) { described_class.new.merge(pt: 'Brasil', 'zh-tw': '巴西', en: false) }

  it 'finds a locale given as a string or a symbol' do
    expect([translations[:pt], translations['pt'], translations[:'zh-tw'], translations['zh-tw']]).to eq %w[Brasil Brasil 巴西 巴西]
  end

  it 'falls back to the language of a regional locale' do
    expect([translations[:'pt-br'], translations['pt-br'], translations['pt-br-x']]).to all(eq('Brasil'))
  end

  it 'returns nil when neither the locale nor its language is present' do
    expect([translations[:zh], translations['zh-cn'], translations['-pt'], translations[''], translations[nil]]).to all(be_nil)
  end

  it 'returns the stored value when it is false' do
    expect([translations[:en], translations['en'], translations['en-gb']]).to all(be(false))
  end
end
