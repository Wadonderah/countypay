/// All 47 Kenyan counties, in official numbering order (001–047).
enum KenyanCounty {
  mombasa,
  kwale,
  kilifi,
  tanaRiver,
  lamu,
  taitaTaveta,
  garissa,
  wajir,
  mandera,
  marsabit,
  isiolo,
  meru,
  tharakaNithi,
  embu,
  kitui,
  machakos,
  makueni,
  nyandarua,
  nyeri,
  kirinyaga,
  muranga,
  kiambu,
  turkana,
  westPokot,
  samburu,
  transNzoia,
  uasinGishu,
  elgeyoMarakwet,
  nandi,
  baringo,
  laikipia,
  nakuru,
  narok,
  kajiado,
  kericho,
  bomet,
  kakamega,
  vihiga,
  bungoma,
  busia,
  siaya,
  kisumu,
  homaBay,
  migori,
  kisii,
  nyamira,
  nairobi;

  // ---------------------------------------------------------------------------
  // Serialisation
  // ---------------------------------------------------------------------------

  /// Returns the snake_case JSON key, e.g. 'mombasa', 'tana_river'.
  String toJson() => _toSnakeCase(name);

  /// Official zero-padded 3-digit county number (001–047).
  String get code {
    // index is 0-based; county numbers are 1-based.
    final n = index + 1;
    return n.toString().padLeft(3, '0');
  }

  /// Human-readable county name, e.g. 'Mombasa', 'Tana River'.
  String get displayName {
    switch (this) {
      case KenyanCounty.mombasa:
        return 'Mombasa';
      case KenyanCounty.kwale:
        return 'Kwale';
      case KenyanCounty.kilifi:
        return 'Kilifi';
      case KenyanCounty.tanaRiver:
        return 'Tana River';
      case KenyanCounty.lamu:
        return 'Lamu';
      case KenyanCounty.taitaTaveta:
        return 'Taita Taveta';
      case KenyanCounty.garissa:
        return 'Garissa';
      case KenyanCounty.wajir:
        return 'Wajir';
      case KenyanCounty.mandera:
        return 'Mandera';
      case KenyanCounty.marsabit:
        return 'Marsabit';
      case KenyanCounty.isiolo:
        return 'Isiolo';
      case KenyanCounty.meru:
        return 'Meru';
      case KenyanCounty.tharakaNithi:
        return 'Tharaka-Nithi';
      case KenyanCounty.embu:
        return 'Embu';
      case KenyanCounty.kitui:
        return 'Kitui';
      case KenyanCounty.machakos:
        return 'Machakos';
      case KenyanCounty.makueni:
        return 'Makueni';
      case KenyanCounty.nyandarua:
        return 'Nyandarua';
      case KenyanCounty.nyeri:
        return 'Nyeri';
      case KenyanCounty.kirinyaga:
        return 'Kirinyaga';
      case KenyanCounty.muranga:
        return "Murang'a";
      case KenyanCounty.kiambu:
        return 'Kiambu';
      case KenyanCounty.turkana:
        return 'Turkana';
      case KenyanCounty.westPokot:
        return 'West Pokot';
      case KenyanCounty.samburu:
        return 'Samburu';
      case KenyanCounty.transNzoia:
        return 'Trans-Nzoia';
      case KenyanCounty.uasinGishu:
        return 'Uasin Gishu';
      case KenyanCounty.elgeyoMarakwet:
        return 'Elgeyo-Marakwet';
      case KenyanCounty.nandi:
        return 'Nandi';
      case KenyanCounty.baringo:
        return 'Baringo';
      case KenyanCounty.laikipia:
        return 'Laikipia';
      case KenyanCounty.nakuru:
        return 'Nakuru';
      case KenyanCounty.narok:
        return 'Narok';
      case KenyanCounty.kajiado:
        return 'Kajiado';
      case KenyanCounty.kericho:
        return 'Kericho';
      case KenyanCounty.bomet:
        return 'Bomet';
      case KenyanCounty.kakamega:
        return 'Kakamega';
      case KenyanCounty.vihiga:
        return 'Vihiga';
      case KenyanCounty.bungoma:
        return 'Bungoma';
      case KenyanCounty.busia:
        return 'Busia';
      case KenyanCounty.siaya:
        return 'Siaya';
      case KenyanCounty.kisumu:
        return 'Kisumu';
      case KenyanCounty.homaBay:
        return 'Homa Bay';
      case KenyanCounty.migori:
        return 'Migori';
      case KenyanCounty.kisii:
        return 'Kisii';
      case KenyanCounty.nyamira:
        return 'Nyamira';
      case KenyanCounty.nairobi:
        return 'Nairobi';
    }
  }

  // ---------------------------------------------------------------------------
  // Parsing
  // ---------------------------------------------------------------------------

  /// Parse any reasonable string representation into a [KenyanCounty].
  ///
  /// Accepts snake_case ('tana_river'), camelCase ('tanaRiver'), display name
  /// ('Tana River'), and plain lower-case ('mombasa').  The match is
  /// case-insensitive.
  factory KenyanCounty.fromString(String s) {
    final normalised = s.trim().toLowerCase();

    // Try exact snake_case match first (the canonical toJson() form).
    for (final county in KenyanCounty.values) {
      if (_toSnakeCase(county.name) == normalised) {
        return county;
      }
    }

    // Try camelCase / enum name match.
    for (final county in KenyanCounty.values) {
      if (county.name.toLowerCase() == normalised) {
        return county;
      }
    }

    // Try display name match (strip punctuation for a loose compare).
    final normalisedNoPunct = normalised.replaceAll(RegExp(r"[^a-z0-9]"), '');
    for (final county in KenyanCounty.values) {
      final displayNorm = county.displayName
          .toLowerCase()
          .replaceAll(RegExp(r"[^a-z0-9]"), '');
      if (displayNorm == normalisedNoPunct) {
        return county;
      }
    }

    throw ArgumentError.value(s, 'county', 'Unknown KenyanCounty');
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Convert a camelCase string to snake_case, e.g. 'tanaRiver' → 'tana_river'.
String _toSnakeCase(String camel) {
  return camel.replaceAllMapped(
    RegExp(r'([A-Z])'),
    (m) => '_${m.group(0)!.toLowerCase()}',
  );
}
