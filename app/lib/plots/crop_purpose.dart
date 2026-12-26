/// The intended use (Verwendungszweck) of a crop, and which authorised uses fit it
/// (ADR-113). Where neither the plot nor the name says it, it is unknown and never
/// assumed to fit.
library;

import '../products/product.dart';
import 'crop_catalog.dart';

/// Keys as stored with the plot; the server has the same (`app/plots/purposes.py`).
abstract final class CropPurpose {
  static const grain = 'grain';
  static const silage = 'silage';
  static const ccm = 'ccm';
  static const feed = 'feed';
  static const biofuel = 'biofuel';
  static const seed = 'seed';
  static const ware = 'ware';
  static const processing = 'processing';
  static const starch = 'starch';
  static const qualityAb = 'quality_ab';
  static const qualityC = 'quality_c';
  static const qualityE = 'quality_e';
  static const brewing = 'brewing';
  static const wholecrop = 'wholecrop';
  static const oil = 'oil';
  static const fibre = 'fibre';
  static const forage = 'forage';

  /// Of vineyards, never stored: the app knows no table grapes.
  static const wine = 'wine';
}

/// A crop with what it is grown for; null where that is not known.
typedef CropUse = ({String code, String? purpose});

/// A crop as entered: grain and silage maize share their EPPO code.
typedef CropKey = ({String code, String name, String? purpose});

const _cereal = [CropPurpose.grain, CropPurpose.seed];
const _wholeCereal = [CropPurpose.grain, CropPurpose.wholecrop, CropPurpose.seed];
const _barley = [CropPurpose.grain, CropPurpose.brewing, CropPurpose.seed];
const _forage = [CropPurpose.forage, CropPurpose.seed];
const _fibre = [CropPurpose.oil, CropPurpose.fibre, CropPurpose.seed];
const _wholeOrGrain = [CropPurpose.grain, CropPurpose.wholecrop];

/// What is offered: only where an authorised use (BVL data of 26.12.2026) or the
/// fertiliser need depends on it.
const _offered = <String, List<String>>{
  'ZEAMX': [
    CropPurpose.grain,
    CropPurpose.silage,
    CropPurpose.ccm,
    CropPurpose.feed,
    CropPurpose.biofuel,
    CropPurpose.seed,
  ],
  'SOLTU': [CropPurpose.ware, CropPurpose.processing, CropPurpose.starch, CropPurpose.seed],
  'TRZAW': [
    CropPurpose.qualityAb,
    CropPurpose.qualityC,
    CropPurpose.qualityE,
    CropPurpose.brewing,
    CropPurpose.wholecrop,
    CropPurpose.seed,
  ],
  'TRZAS': _barley,
  'HORVW': _barley,
  'HORVS': _barley,
  'SECCW': _wholeCereal,
  'TTLWI': _wholeCereal,
  'TRZDW': _cereal,
  'TRZDS': _cereal,
  'TRZSP': _cereal,
  '3SPWC': _cereal,
  '3SPSC': _cereal,
  'TRZDI': _cereal,
  'TRZMO': _cereal,
  'SECCS': _cereal,
  'TTLSO': _cereal,
  'AVESA': _cereal,
  'AVESW': _cereal,
  'BRSNW': _cereal,
  'BRSNS': _cereal,
  'BRSSA': _cereal,
  'CMASA': _cereal,
  'SINAL': _cereal,
  'PIBSA': _cereal,
  'VICFM': _cereal,
  'LUPAN': _cereal,
  'LUPLU': _cereal,
  'LUPAL': _cereal,
  'LENCU': _cereal,
  'FAGES': _cereal,
  'HELAN': _wholeOrGrain,
  'SORSS': _wholeOrGrain,
  'LIUUT': _fibre,
  'CNISA': _fibre,
  'MEDSA': _forage,
  'TRFPR': _forage,
  'TRFRE': _forage,
  'TRFIN': _forage,
  'ONBVI': _forage,
  'LOLMU': _forage,
  'LOLMG': _forage,
  'LOLPE': _forage,
};

/// What a name already says: names of the crop list and the usual ones of own entries.
const _byName = <(String, String), String>{
  ('ZEAMX', 'körnermais'): CropPurpose.grain,
  ('ZEAMX', 'silomais'): CropPurpose.silage,
  ('ZEAMX', 'futtermais'): CropPurpose.feed,
  ('ZEAMX', 'ccm'): CropPurpose.ccm,
  ('ZEAMX', 'corn-cob-mix'): CropPurpose.ccm,
  ('SOLTU', 'speisekartoffel'): CropPurpose.ware,
  ('SOLTU', 'speisekartoffeln'): CropPurpose.ware,
  ('SOLTU', 'stärkekartoffel'): CropPurpose.starch,
  ('SOLTU', 'stärkekartoffeln'): CropPurpose.starch,
  ('SOLTU', 'pflanzkartoffel'): CropPurpose.seed,
  ('SOLTU', 'pflanzkartoffeln'): CropPurpose.seed,
  ('LIUUT', 'öllein'): CropPurpose.oil,
  ('LIUUT', 'faserlein'): CropPurpose.fibre,
  ('HORVS', 'braugerste'): CropPurpose.brewing,
  ('HORVS', 'sommerbraugerste'): CropPurpose.brewing,
  ('HORVW', 'winterbraugerste'): CropPurpose.brewing,
};

/// The purpose the [name] of a crop stands for, e.g. of "Körnermais".
String? purposeOfName(String code, String name) => _byName[(code, name.trim().toLowerCase())];

/// Purposes to choose from for a crop; empty where nothing depends on it. One that is a
/// crop of its own in the list is left to it: "Körnermais" does not offer silage.
List<String> purposesOf(String code, String name) {
  final own = purposeOfName(code, name);
  final others = {
    if (own != null)
      for (final c in arableCrops)
        if (c.code == code && purposeOfName(code, c.name) != own) purposeOfName(code, c.name),
  };
  return [
    for (final p in _offered[code] ?? const <String>[])
      if (!others.contains(p)) p,
  ];
}

/// Code of a purpose in the BVL code list 31 -> purposes it certainly means and
/// purposes it certainly does not. Everything else, also a code not listed here, is an
/// open question.
const _limits = <String, ({Set<String> fits, Set<String> not})>{
  // Maize. The BVL data do not say what "Futtermais" covers.
  'KO001': (fits: {CropPurpose.grain, CropPurpose.feed}, not: {}),
  'KO002': (fits: {CropPurpose.grain}, not: {CropPurpose.silage}),
  'KO003': (fits: {CropPurpose.silage}, not: {CropPurpose.grain}),
  'KO005': (fits: {CropPurpose.feed}, not: {}),
  'NPBKP': (fits: {CropPurpose.biofuel}, not: {}),
  // Potatoes.
  'NPSKA': (fits: {CropPurpose.ware}, not: {CropPurpose.starch, CropPurpose.seed}),
  'NPTKA': (fits: {CropPurpose.starch}, not: {CropPurpose.ware, CropPurpose.seed}),
  'NPPKA': (
    fits: {CropPurpose.seed},
    not: {CropPurpose.ware, CropPurpose.processing, CropPurpose.starch},
  ),
  'NPSWI': (fits: {CropPurpose.ware, CropPurpose.processing}, not: {CropPurpose.seed}),
  // Oil and fibre plants.
  'KO02331': (fits: {CropPurpose.oil, CropPurpose.grain}, not: {}),
  'KO0234': (fits: {CropPurpose.oil, CropPurpose.grain}, not: {}),
  'NGOEL': (fits: {CropPurpose.oil}, not: {}),
  'NPLOX': (fits: {CropPurpose.oil}, not: {CropPurpose.fibre}),
  'NGFAS': (fits: {CropPurpose.fibre}, not: {}),
  'NPLFX': (fits: {CropPurpose.fibre}, not: {CropPurpose.oil}),
  // Forage.
  'NEFSX': (fits: {CropPurpose.forage}, not: {CropPurpose.seed}),
  // Grapes.
  'NPAWK': (fits: {CropPurpose.wine}, not: {}),
  'KO016': (fits: {CropPurpose.wine}, not: {}),
  'NPAWW': (fits: {CropPurpose.wine}, not: {}),
  'KO0160': (fits: {CropPurpose.wine}, not: {}),
  'NPAWT': (fits: {}, not: {CropPurpose.wine}),
};

/// Only for seed or planting material.
const _seedOnly = {'NESZS', 'NESXX', 'NEPEX', 'KO0250'};

/// "Ausgenommen …": what the use is not for.
const _excluded = <String, Set<String>>{
  'NNESX': {CropPurpose.seed},
  'KO0231': {CropPurpose.seed},
  'NESXA': {CropPurpose.seed},
  'NNSXX': {CropPurpose.seed},
  'NNEPX': {CropPurpose.seed},
  'NPAPK': {CropPurpose.seed},
  'NNPXX': {CropPurpose.seed},
  'NNESB': {CropPurpose.seed, CropPurpose.brewing},
  'NNESK': {CropPurpose.seed, CropPurpose.brewing},
  'NNEXB': {CropPurpose.brewing},
  'NPAPT': {CropPurpose.seed, CropPurpose.starch},
};

/// "Nicht für die Erzeugung von …": holds in addition, and the app cannot tell.
const _conditions = {'NPNNX', 'NPNNF'};

/// Whether [use] is authorised for a crop grown for [purpose]; null where that is
/// open: the purpose is not known, the BVL's wording leaves it open, or the data were
/// synced before they had the purposes.
///
/// Several purposes of a use are alternatives; exclusions hold in any case.
bool? purposeFits(ProductUse use, String? purpose) {
  final given = use.purposes;
  if (given == null) return null;
  if (given.isEmpty) return true;
  if (purpose == null) return null;

  final codes = {for (final p in given) p.code};
  var open = codes.any(_conditions.contains);
  final limits = <bool?>[];
  var seed = 0;
  for (final code in codes.difference(_conditions)) {
    if (_excluded[code] case final not?) {
      if (not.contains(purpose)) return false;
    } else if (_seedOnly.contains(code)) {
      seed++;
      limits.add(purpose == CropPurpose.seed);
    } else {
      final limit = _limits[code];
      limits.add(
        limit == null
            ? null
            : limit.fits.contains(purpose)
            ? true
            : (limit.not.contains(purpose) ? false : null),
      );
    }
  }
  if (limits.isNotEmpty) {
    if (limits.contains(true)) {
      // "Faserlein" together with "zur Saatguterzeugung": either, or only both at once?
      final mixed = seed > 0 && seed < limits.length;
      if (mixed && limits.any((l) => l != true)) open = true;
    } else if (limits.contains(null)) {
      open = true;
    } else {
      return false;
    }
  }
  return open ? null : true;
}
