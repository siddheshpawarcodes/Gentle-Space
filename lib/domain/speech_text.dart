/// Splits the first finished sentence off [text], or null if none is finished yet.
(String, String)? takeSentence(String text) {
  final m = RegExp(r'[.!?…]+["”)]?\s+').firstMatch(text);
  return m == null ? null : (text.substring(0, m.end).trim(), text.substring(m.end));
}

/// Removes markdown marks and emojis, which speech engines read out loud.
String speakable(String text) =>
    // ignore: valid_regexps (the analyzer does not know Extended_Pictographic; the test covers it)
    text.replaceAll(RegExp(r'[*_#`~]|\p{Extended_Pictographic}|\uFE0F', unicode: true), '').trim();
