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

    BYTE_CODE_POINTS = Array.new(128).tap do |table|
      CODE_POINTS.each do |char, emoji|
        table[char.ord] = emoji
        table[char.upcase.ord] = emoji
      end
    end.freeze
    private_constant :BYTE_CODE_POINTS

    # @return [String] the emoji flag for this country
    #
    # The emoji flag for this country, using Unicode Regional Indicator characters. e.g: "U+1F1FA U+1F1F8" for 🇺🇸
    def emoji_flag
      flag = +''
      alpha2.each_byte do |byte|
        emoji = BYTE_CODE_POINTS[byte]
        flag << emoji if emoji
      end
      flag.freeze
    end
  end
end
