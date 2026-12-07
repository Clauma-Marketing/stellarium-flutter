/// Binary star registrations can carry two names: one registration number
/// covers both stars of the pair. Star A is the registered star itself,
/// star B its companion.
///
/// The registry sends the name to show in `info.name`, already holding both
/// names ("Anna & Ben"), and the single names in `info.star_names`. The app
/// shows `info.name` as delivered and never joins names itself.
library;

/// Clean an optional second name: null when missing or blank.
String? cleanSecondName(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// The two single names of a pair as the registry sends them in
/// `info.star_names` (first star first). Null unless it is a list of exactly
/// two non-blank names: only then is a registration treated as a pair.
List<String>? parseStarNames(Object? value) {
  if (value is! List || value.length != 2) return null;
  final first = cleanSecondName(value[0]);
  final second = cleanSecondName(value[1]);
  if (first == null || second == null) return null;
  return [first, second];
}

/// The first name of a pair, worked out from the combined name and the
/// second name. Only a fallback for saved stars that did not store the first
/// name: it returns the combined name unchanged unless that ends in
/// " & <second name>".
String firstPairName(String displayName, String secondName) {
  final suffix = ' & $secondName';
  if (displayName.endsWith(suffix) && displayName.length > suffix.length) {
    return displayName.substring(0, displayName.length - suffix.length);
  }
  return displayName;
}

/// Format a separation in arcseconds, e.g. `13.5″`. Whole numbers drop the
/// decimal, anything else keeps one.
String formatSeparation(double arcseconds) {
  final rounded = (arcseconds * 10).round() / 10;
  final text = rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toStringAsFixed(1);
  return '$text″';
}

/// The companion star of a binary registration (star B), as sent by the
/// registry lookup in `second_star`.
class SecondStar {
  /// The name given to the companion
  final String name;

  /// Right ascension in decimal degrees
  final double rightAscension;

  /// Declination in decimal degrees
  final double declination;

  /// Sexagesimal J2000 coordinates as the registry formats them
  final String j2000Ra;
  final String j2000Dec;

  /// Visual magnitude, when known
  final double? vMagnitude;

  /// Distance between the two stars in arcseconds
  final double? separation;

  /// Direction from star A to star B in degrees, from north through east
  final double? positionAngle;

  /// Component letter(s) in the double star catalog, e.g. "B"
  final String component;

  /// Washington Double Star catalog id
  final String wdsId;

  const SecondStar({
    required this.name,
    required this.rightAscension,
    required this.declination,
    this.j2000Ra = '',
    this.j2000Dec = '',
    this.vMagnitude,
    this.separation,
    this.positionAngle,
    this.component = '',
    this.wdsId = '',
  });

  /// Parse the registry's `second_star` object. Returns null when it is
  /// missing, has no name or no usable position.
  static SecondStar? tryParse(Object? json) {
    if (json is! Map) return null;
    final name = cleanSecondName(json['name']);
    final ra = _num(json['ra']);
    final dec = _num(json['de']);
    if (name == null || ra == null || dec == null) return null;
    final separation = _num(json['separation']);
    return SecondStar(
      name: name,
      rightAscension: ra,
      declination: dec,
      j2000Ra: json['j2000ra'] as String? ?? '',
      j2000Dec: json['j2000dec'] as String? ?? '',
      vMagnitude: _num(json['vmag']),
      separation: separation != null && separation > 0 ? separation : null,
      positionAngle: _num(json['position_angle']),
      component: json['component']?.toString() ?? '',
      wdsId: json['wds_id']?.toString() ?? '',
    );
  }

  static double? _num(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }
}
