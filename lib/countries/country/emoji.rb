# frozen_string_literal: true

module ISO3166
  module Emoji
    CODE_POINTS = {
      'a' => '🇦',
      'b' => '🇧',
      'c' => '🇨',
      'd' => '🇩',
      'e' => '🇪',
      'f' => '🇫',
      'g' => '🇬',
      'h' => '🇭',
      'i' => '🇮',
      'j' => '🇯',
      'k' => '🇰',
      'l' => '🇱',
      'm' => '🇲',
      'n' => '🇳',
      'o' => '🇴',
      'p' => '🇵',
      'q' => '🇶',
      'r' => '🇷',
      's' => '🇸',
      't' => '🇹',
      'u' => '🇺',
      'v' => '🇻',
      'w' => '🇼',
      'x' => '🇽',
      'y' => '🇾',
      'z' => '🇿'
    }.freeze

    BYTE_CODE_POINTS = CODE_POINTS.merge(CODE_POINTS.transform_keys(&:upcase)).transform_keys(&:ord).freeze
    private_constant :BYTE_CODE_POINTS

    # @return [String] the emoji flag for this country
    #
    # The emoji flag for this country, using Unicode Regional Indicator characters. e.g: "U+1F1FA U+1F1F8" for 🇺🇸
    def emoji_flag
      # Some non-ASCII characters, such as the Kelvin sign, downcase to an ASCII letter
      code = alpha2.ascii_only? ? alpha2 : alpha2.downcase
      flag = +''
      code.each_byte { |byte| flag << BYTE_CODE_POINTS.fetch(byte, '') }
      flag.freeze
    end
  end
end
