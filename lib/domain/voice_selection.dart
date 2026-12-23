// Android does not report a voice's gender; these are Google TTS voice codes.
// shortcut: other engines fall back to a pitch change, add their codes here if needed.
const _androidMale = {'iol', 'iom', 'tpd', 'gbb', 'gbd', 'rjs', 'aub', 'aud', 'ene', 'end'};
const _androidFemale = {'tpc', 'tpf', 'sfg', 'iob', 'iog', 'gba', 'gbc', 'gbg', 'aua', 'auc', 'ena', 'enc'};

String? _genderOf(Map<String, String> v) {
  if (v['gender'] != null) return v['gender'];
  final code = RegExp(r'-x-([a-z]+)').firstMatch(v['name'] ?? '')?.group(1);
  if (_androidMale.contains(code)) return 'male';
  if (_androidFemale.contains(code)) return 'female';
  return null;
}

/// Best offline English voice of that gender (any gender when [male] is null), or null if none.
Map<String, String>? pickVoice(List<Map<String, String>> voices, {required bool? male}) {
  final wanted = male == null ? null : (male ? 'male' : 'female');
  final matches = voices.where((v) {
    final id = v['identifier'] ?? '';
    return (v['locale'] ?? '').startsWith('en') &&
        v['network_required'] != '1' &&
        !(v['features'] ?? '').contains('notInstalled') &&
        // Apple's robotic and novelty voices are not calming.
        !id.contains('eloquence') &&
        !id.contains('speech.synthesis') &&
        (wanted == null || _genderOf(v) == wanted);
  }).toList();

  int score(Map<String, String> v) =>
      switch (v['quality']) {
        'premium' => 40,
        'enhanced' || 'very high' => 30,
        'high' => 20,
        _ => 0,
      } +
      (const {'Samantha', 'Daniel'}.contains(v['name']) ? 2 : 0) +
      (v['locale'] == 'en-US' ? 1 : 0);

  matches.sort((a, b) => score(b) - score(a));
  return matches.firstOrNull;
}
