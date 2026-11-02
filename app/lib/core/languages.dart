/// UI languages with their own names; German is the reference (ADR-009, ADR-040).
/// Names are shown in their own language so everyone finds theirs.
const uiLanguages = {'de': 'Deutsch', 'en': 'English', 'pl': 'Polski', 'ro': 'Română'};

/// The languages besides German, e.g. for names of work types.
Iterable<String> get translatedLanguages => uiLanguages.keys.where((l) => l != 'de');
