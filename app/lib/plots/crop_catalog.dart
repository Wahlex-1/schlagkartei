/// The common arable crops with their EPPO codes, in groups: the one list behind the
/// crop picker, the yearly survey and everything that works by crop or crop group
/// (ADR-109). Names and codes are those of the BVL code list 948 (as of 01.12.2026,
/// checked by `crop_catalog_test.dart`); everything else is found in the BVL search.
library;

enum CropGroup { cereals, maize, rootCrops, oilseeds, legumes, forage, other }

class ArableCrop {
  const ArableCrop({
    required this.code,
    required this.name,
    required this.group,
    String? bvlName,
    this.alsoCalled = const [],
  }) : _bvlName = bvlName; // ignore: prefer_initializing_formals, named private parameter

  /// EPPO code. Not unique in the list: grain and silage maize share ZEAMX.
  final String code;

  /// The German name shown and stored with the plot.
  final String name;
  final CropGroup group;
  final String? _bvlName;

  /// Other words the search finds it by.
  final List<String> alsoCalled;

  /// The name in the BVL code list.
  String get bvlName => _bvlName ?? name;
}

const arableCrops = <ArableCrop>[
  ArableCrop(
    code: 'TRZAW',
    name: 'Winterweichweizen',
    group: CropGroup.cereals,
    alsoCalled: ['Winterweizen', 'Weizen'],
  ),
  ArableCrop(
    code: 'TRZAS',
    name: 'Sommerweichweizen',
    group: CropGroup.cereals,
    alsoCalled: ['Sommerweizen', 'Weizen'],
  ),
  ArableCrop(
    code: 'TRZDW',
    name: 'Winterhartweizen',
    group: CropGroup.cereals,
    alsoCalled: ['Durum'],
  ),
  ArableCrop(
    code: 'TRZDS',
    name: 'Sommerhartweizen',
    group: CropGroup.cereals,
    alsoCalled: ['Durum'],
  ),
  ArableCrop(code: 'TRZSP', name: 'Dinkel', group: CropGroup.cereals, alsoCalled: ['Spelz']),
  ArableCrop(code: '3SPWC', name: 'Winterdinkel', group: CropGroup.cereals, alsoCalled: ['Spelz']),
  ArableCrop(code: '3SPSC', name: 'Sommerdinkel', group: CropGroup.cereals, alsoCalled: ['Spelz']),
  ArableCrop(code: 'TRZDI', name: 'Emmer', group: CropGroup.cereals),
  ArableCrop(code: 'TRZMO', name: 'Einkorn', group: CropGroup.cereals),
  ArableCrop(code: 'HORVW', name: 'Wintergerste', group: CropGroup.cereals, alsoCalled: ['Gerste']),
  ArableCrop(
    code: 'HORVS',
    name: 'Sommergerste',
    group: CropGroup.cereals,
    alsoCalled: ['Braugerste'],
  ),
  ArableCrop(code: 'SECCW', name: 'Winterroggen', group: CropGroup.cereals),
  ArableCrop(code: 'SECCS', name: 'Sommerroggen', group: CropGroup.cereals),
  ArableCrop(code: 'TTLWI', name: 'Wintertriticale', group: CropGroup.cereals),
  ArableCrop(code: 'TTLSO', name: 'Sommertriticale', group: CropGroup.cereals),
  ArableCrop(code: 'AVESA', name: 'Sommerhafer', group: CropGroup.cereals, alsoCalled: ['Hafer']),
  ArableCrop(code: 'AVESW', name: 'Winterhafer', group: CropGroup.cereals),
  ArableCrop(
    code: 'ZEAMX',
    name: 'Körnermais',
    bvlName: 'Mais',
    group: CropGroup.maize,
    alsoCalled: ['CCM'],
  ),
  ArableCrop(code: 'ZEAMX', name: 'Silomais', bvlName: 'Mais', group: CropGroup.maize),
  ArableCrop(
    code: 'BEAVA',
    name: 'Zuckerrübe',
    group: CropGroup.rootCrops,
    alsoCalled: ['Zuckerrüben', 'Rüben'],
  ),
  ArableCrop(
    code: 'BEAVC',
    name: 'Futterrübe',
    group: CropGroup.rootCrops,
    alsoCalled: ['Futterrüben', 'Rüben', 'Runkelrübe'],
  ),
  ArableCrop(
    code: 'SOLTU',
    name: 'Kartoffel',
    group: CropGroup.rootCrops,
    alsoCalled: ['Kartoffeln'],
  ),
  ArableCrop(
    code: 'SOLTU',
    name: 'Frühkartoffel',
    bvlName: 'Kartoffel',
    group: CropGroup.rootCrops,
    alsoCalled: ['Kartoffeln'],
  ),
  ArableCrop(code: 'BRSNW', name: 'Winterraps', group: CropGroup.oilseeds),
  ArableCrop(code: 'BRSNS', name: 'Sommerraps', group: CropGroup.oilseeds),
  ArableCrop(code: 'BRSSA', name: 'Winterrübsen', group: CropGroup.oilseeds),
  ArableCrop(
    code: 'HELAN',
    name: 'Sonnenblume',
    group: CropGroup.oilseeds,
    alsoCalled: ['Sonnenblumen'],
  ),
  ArableCrop(
    code: 'LIUUT',
    name: 'Lein',
    group: CropGroup.oilseeds,
    alsoCalled: ['Öllein', 'Flachs'],
  ),
  ArableCrop(code: 'CMASA', name: 'Leindotter', group: CropGroup.oilseeds),
  ArableCrop(code: 'SINAL', name: 'Senf', group: CropGroup.oilseeds),
  ArableCrop(code: 'CUUPO', name: 'Ölkürbis', group: CropGroup.oilseeds),
  ArableCrop(
    code: 'PIBST',
    name: 'Erbse',
    group: CropGroup.legumes,
    alsoCalled: ['Körnererbse', 'Erbsen'],
  ),
  ArableCrop(code: 'PIBSA', name: 'Futtererbse', group: CropGroup.legumes, alsoCalled: ['Erbsen']),
  ArableCrop(code: 'GLXMA', name: 'Sojabohne', group: CropGroup.legumes, alsoCalled: ['Soja']),
  ArableCrop(
    code: 'VICFM',
    name: 'Ackerbohne',
    group: CropGroup.legumes,
    alsoCalled: ['Ackerbohnen'],
  ),
  ArableCrop(
    code: 'LUPAN',
    name: 'Blaue Lupine',
    group: CropGroup.legumes,
    alsoCalled: ['Süßlupine'],
  ),
  ArableCrop(
    code: 'LUPLU',
    name: 'Gelbe Lupine',
    group: CropGroup.legumes,
    alsoCalled: ['Süßlupine'],
  ),
  ArableCrop(
    code: 'LUPAL',
    name: 'Weiße Lupine',
    group: CropGroup.legumes,
    alsoCalled: ['Süßlupine'],
  ),
  ArableCrop(code: 'LENCU', name: 'Speiselinse', group: CropGroup.legumes, alsoCalled: ['Linsen']),
  ArableCrop(code: 'CIEAR', name: 'Kichererbse', group: CropGroup.legumes),
  ArableCrop(
    code: 'NNKGS',
    name: 'Kleegras',
    group: CropGroup.forage,
    alsoCalled: ['Kleegrasgemenge'],
  ),
  ArableCrop(code: 'MEDSA', name: 'Luzerne', group: CropGroup.forage),
  ArableCrop(code: 'TRFPR', name: 'Rotklee', group: CropGroup.forage, alsoCalled: ['Klee']),
  ArableCrop(code: 'TRFRE', name: 'Weißklee', group: CropGroup.forage, alsoCalled: ['Klee']),
  ArableCrop(code: 'TRFIN', name: 'Inkarnatklee', group: CropGroup.forage, alsoCalled: ['Klee']),
  ArableCrop(code: 'ONBVI', name: 'Esparsette', group: CropGroup.forage),
  ArableCrop(
    code: 'LOLMU',
    name: 'Welsches Weidelgras',
    group: CropGroup.forage,
    alsoCalled: ['Ackergras', 'Feldgras'],
  ),
  ArableCrop(
    code: 'LOLMG',
    name: 'Einjähriges Weidelgras',
    group: CropGroup.forage,
    alsoCalled: ['Ackergras', 'Feldgras'],
  ),
  ArableCrop(
    code: 'LOLPE',
    name: 'Deutsches Weidelgras',
    group: CropGroup.forage,
    alsoCalled: ['Ackergras', 'Feldgras'],
  ),
  ArableCrop(
    code: 'NNNFW',
    name: 'Wiesen, Weiden',
    group: CropGroup.forage,
    alsoCalled: ['Grünland', 'Mähweide'],
  ),
  ArableCrop(code: 'FAGES', name: 'Buchweizen', group: CropGroup.other),
  ArableCrop(
    code: 'SORSS',
    name: 'Sorghum-Hirse',
    group: CropGroup.other,
    alsoCalled: ['Hirse', 'Körnerhirse'],
  ),
  ArableCrop(
    code: 'PANMI',
    name: 'Echte Rispenhirse',
    group: CropGroup.other,
    alsoCalled: ['Hirse'],
  ),
  ArableCrop(code: 'CNISA', name: 'Hanf', group: CropGroup.other),
  ArableCrop(code: 'NIOTA', name: 'Tabak', group: CropGroup.other),
  ArableCrop(
    code: 'SIPPE',
    name: 'Durchwachsene Silphie',
    group: CropGroup.other,
    alsoCalled: ['Silphie'],
  ),
  ArableCrop(
    code: 'MISSS',
    name: 'Miscanthus',
    group: CropGroup.other,
    alsoCalled: ['Chinaschilf'],
  ),
  ArableCrop(code: 'HELTU', name: 'Topinambur', group: CropGroup.other),
  ArableCrop(code: 'ZEAMS', name: 'Zuckermais', group: CropGroup.other),
  ArableCrop(
    code: 'YSTIL',
    name: 'Stilllegungsflächen',
    group: CropGroup.other,
    alsoCalled: ['Brache'],
  ),
];

/// The crops of [group], in the order of the list.
List<ArableCrop> cropsIn(CropGroup group) => [
  for (final c in arableCrops)
    if (c.group == group) c,
];

/// EPPO codes of [group], e.g. to match uses or plots.
Set<String> cropCodesIn(CropGroup group) => {for (final c in cropsIn(group)) c.code};

/// The group of an EPPO [code]; null for a crop outside the list.
CropGroup? cropGroupOf(String code) => arableCrops.where((c) => c.code == code).firstOrNull?.group;

/// Crops matching every word of [query] in name, other names or code; all for an
/// empty query.
List<ArableCrop> searchCrops(String query) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  return [
    for (final c in arableCrops)
      if (words.every(
        (w) => [c.name, c.bvlName, c.code, ...c.alsoCalled].any((t) => t.toLowerCase().contains(w)),
      ))
        c,
  ];
}
