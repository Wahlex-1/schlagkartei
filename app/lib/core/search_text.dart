const _plain = {
  'ä': 'a', 'á': 'a', 'à': 'a', 'â': 'a', 'ă': 'a', 'ą': 'a', 'ã': 'a', //
  'ç': 'c', 'ć': 'c', 'č': 'c',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'ę': 'e',
  'í': 'i', 'î': 'i', 'ï': 'i', 'ì': 'i',
  'ł': 'l', 'ñ': 'n', 'ń': 'n',
  'ö': 'o', 'ó': 'o', 'ò': 'o', 'ô': 'o',
  'ś': 's', 'š': 's', 'ș': 's', 'ş': 's', 'ß': 'ss',
  'ț': 't', 'ţ': 't',
  'ü': 'u', 'ú': 'u', 'ù': 'u', 'û': 'u',
  'ź': 'z', 'ż': 'z', 'ž': 'z',
};

const _spelledOut = {'ä': 'ae', 'ö': 'oe', 'ü': 'ue'};

String _map(String text, Map<String, String> letters) =>
    text.split('').map((c) => letters[c] ?? c).join();

/// Whether every word of [query] occurs in one of [texts], in any case and with
/// or without umlauts and accents: "frasen" and "fraesen" both find "Fräsen".
bool matchesSearch(String query, Iterable<String?> texts) {
  final lower = texts.nonNulls.join(' ').toLowerCase();
  final all = '${_map(lower, _plain)} ${_map(_map(lower, _spelledOut), _plain)}';
  return _map(query.toLowerCase(), _plain).split(RegExp(r'\s+')).every(all.contains);
}
