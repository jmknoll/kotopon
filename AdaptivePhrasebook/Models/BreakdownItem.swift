struct BreakdownItem: Codable, Hashable {
    var token: String    // kanji / kana form as it appears in the translation
    var reading: String  // hiragana or katakana reading
    var romaji: String   // romanization for ease of reading
    var gloss: String    // English meaning
}
