import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../features/onboarding/onboarding_service.dart';
import '../l10n/app_localizations.dart';
import '../services/analytics_service.dart';
import '../services/firestore_sync_service.dart';
import '../services/notification_preferences.dart';
import '../services/saved_stars_service.dart';
import '../utils/binary_pair.dart';
import '../utils/star_visibility.dart';
import 'binary_pair_diagram.dart';

/// Star registration info from the celestial registry API
class StarRegistryInfo {
  /// The registered name. For a binary pair with two names this is star A.
  final String name;

  /// The single names of a binary pair with two names (first star first),
  /// null for every other registration. [name] then already holds both.
  final List<String>? starNames;
  final String registrationDate;
  final String registrationNumber;
  final String register;

  StarRegistryInfo({
    required this.name,
    this.starNames,
    required this.registrationDate,
    required this.registrationNumber,
    required this.register,
  });

  factory StarRegistryInfo.fromJson(Map<String, dynamic> json) {
    return StarRegistryInfo(
      name: json['name'] as String? ?? 'Unknown',
      starNames: parseStarNames(json['star_names']),
      registrationDate: json['registration_date'] as String? ?? 'Unknown',
      registrationNumber: json['registration_number'] as String? ?? '',
      register: json['register'] as String? ?? '',
    );
  }

  /// Whether this registration names both stars of a binary pair
  bool get hasSecondName => starNames != null;

  /// The name of star A alone, for a pair
  String? get nameA => starNames?[0];

  /// The name of star B alone, for a pair
  String? get nameB => starNames?[1];

  /// The name to show for the registration, exactly as the registry sends
  /// it. For a pair that is already both names ("Anna & Ben").
  String get displayName => name;
}

/// What kind of object the info sheet is describing
enum SkyObjectKind { star, planet, moon, sun, other }

/// Work out the kind of an object from the engine's model name ("star",
/// "jpl_sso", "dso", ...) and its type codes ("Pla", "Moo", "Sun", ...).
/// Objects of unknown model count as stars.
SkyObjectKind skyObjectKindFor({String? model, List<String> types = const []}) {
  if (types.contains('Sun')) return SkyObjectKind.sun;
  if (types.contains('Moo')) return SkyObjectKind.moon;
  if (types.contains('Pla')) return SkyObjectKind.planet;
  if (model == null || model.isEmpty || model == 'star') {
    return SkyObjectKind.star;
  }
  return SkyObjectKind.other;
}

/// Star model data from the celestial registry API
class StarModelData {
  final String identifier;
  final String shortName;
  final String spectralType;
  final double declination;
  final double rightAscension;
  final String j2000Dec;
  final String j2000Ra;
  final double? parallax;
  final double? bMagnitude;
  final double? vMagnitude;
  final String objectType;
  final bool isDoubleOrMultiple;

  /// Distance from the observer in astronomical units (solar system objects)
  final double? distanceAu;

  /// Lit fraction of the disc, 0-1 (planets and moons)
  final double? illumination;

  StarModelData({
    required this.identifier,
    required this.shortName,
    required this.spectralType,
    required this.declination,
    required this.rightAscension,
    required this.j2000Dec,
    required this.j2000Ra,
    this.parallax,
    this.bMagnitude,
    this.vMagnitude,
    required this.objectType,
    required this.isDoubleOrMultiple,
    this.distanceAu,
    this.illumination,
  });

  factory StarModelData.fromJson(
    Map<String, dynamic> json, {
    String? identifier,
    String? shortName,
    String? objectType,
  }) {
    // Handle case-insensitive field names (API may send Vmag or vmag)
    double? getNum(String key) {
      final value = json[key] ??
          json[key.toLowerCase()] ??
          json[key[0].toUpperCase() + key.substring(1)];
      return (value as num?)?.toDouble();
    }

    return StarModelData(
      identifier: identifier ?? json['identifier'] as String? ?? '',
      shortName: shortName ?? json['short_name'] as String? ?? '',
      spectralType:
          json['spect_t'] as String? ?? json['Spect_t'] as String? ?? '',
      declination: getNum('de') ?? 0.0,
      rightAscension: getNum('ra') ?? 0.0,
      j2000Dec: json['j2000dec'] as String? ?? '',
      j2000Ra: json['j2000ra'] as String? ?? '',
      parallax: getNum('plx'),
      bMagnitude: getNum('Bmag') ?? getNum('bmag'),
      vMagnitude: getNum('Vmag') ?? getNum('vmag'),
      objectType: objectType ?? json['otype'] as String? ?? '',
      isDoubleOrMultiple: json['isDoubleOrMultipleStar'] == '1',
    );
  }

  /// Calculate distance in light years from parallax (in milliarcseconds)
  double? get distanceLightYears {
    if (parallax == null || parallax! <= 0) return null;
    // Distance in parsecs = 1000 / parallax (mas)
    // 1 parsec = 3.26156 light years
    return (1000 / parallax!) * 3.26156;
  }

  /// Get the search identifier formatted with space (e.g., "HIP14778" -> "HIP 14778")
  String get searchIdentifier {
    final match = RegExp(r'^([A-Za-z]+)(\d.*)$').firstMatch(identifier);
    if (match != null) {
      return '${match.group(1)} ${match.group(2)}';
    }
    return identifier;
  }

  /// Get HIP identifier formatted as "HIP {number}" for persistent labels
  /// Returns null if no HIP number is found
  String? get hipIdentifier {
    // Check if identifier itself is a HIP number
    final hipMatch = RegExp(r'^HIP\s*(\d+)', caseSensitive: false).firstMatch(identifier);
    if (hipMatch != null) {
      return 'HIP ${hipMatch.group(1)}';
    }
    return null;
  }
}

/// Complete star info combining registry and model data
class StarInfo {
  final bool found;
  final String model;
  final String shortName;
  final StarModelData? modelData;
  final StarRegistryInfo? registryInfo;
  final bool isRegistered;
  final String?
      removalReason; // If star was removed from registry, this contains the reason
  final List<String> names; // All names/identifiers from API
  final SkyObjectKind kind;

  /// The companion star of a binary registration with two names. Null unless
  /// the registry sent both a second name and the companion's position.
  final SecondStar? secondStar;

  StarInfo({
    required this.found,
    required this.model,
    required this.shortName,
    this.modelData,
    this.registryInfo,
    this.isRegistered = false,
    this.removalReason,
    this.names = const [],
    this.kind = SkyObjectKind.star,
    this.secondStar,
  });

  /// Whether this object is a star. Planets, deep sky objects, satellites and
  /// the like can't be named, so the naming offer is only shown for stars.
  bool get isStar => kind == SkyObjectKind.star;

  /// Get HIP identifier formatted as "HIP {number}" for persistent labels
  /// Searches modelData.identifier first, then names array
  /// Returns null if no HIP number is found
  String? get hipIdentifier {
    // First check modelData.hipIdentifier
    final mdHip = modelData?.hipIdentifier;
    if (mdHip != null) return mdHip;

    // Then search names array
    for (final name in names) {
      final hipMatch = RegExp(r'^HIP\s*(\d+)', caseSensitive: false).firstMatch(name);
      if (hipMatch != null) {
        return 'HIP ${hipMatch.group(1)}';
      }
    }
    return null;
  }

  factory StarInfo.fromApiResponse(Map<String, dynamic> json) {
    final info = json['info'] as Map<String, dynamic>?;
    final modelData = json['model_data'] as Map<String, dynamic>?;
    final hasRegistry = info != null && info['resolved'] == true;

    // Check if there's a message (e.g., "refund" means star was removed)
    final message = json['message'] as String?;
    final wasFoundExplicit = json['found'] as bool?;

    // If found is explicitly false and there's a message, star was removed
    if (wasFoundExplicit == false && message != null) {
      debugPrint(
          'StarInfo.fromApiResponse: Star removed from registry. Reason: $message');
      return StarInfo(
        found: false,
        model: 'star',
        shortName: '',
        removalReason: message,
      );
    }

    // Determine if star was found - either explicit 'found' field or presence of model_data/match
    final wasFound = wasFoundExplicit ??
        (modelData != null ||
            json['match'] != null ||
            json['short_name'] != null);

    // Extract identifier - try root 'match', then model_data 'identifier'
    String identifier = json['match'] as String? ?? '';
    if (identifier.isEmpty && modelData != null) {
      identifier = modelData['identifier'] as String? ?? '';
    }
    // Parse names array
    final names = (json['names'] as List<dynamic>?)?.cast<String>() ?? [];

    // Also try to find HIP from names array if identifier is still empty
    if (identifier.isEmpty) {
      for (final name in names) {
        if (name.startsWith('HIP')) {
          identifier = name;
          break;
        }
      }
    }

    final shortName = json['short_name'] as String? ?? '';
    final types = (json['types'] as List<dynamic>?)?.cast<String>() ?? [];
    final objectType = types.isNotEmpty ? types.first : '';

    debugPrint(
        'StarInfo.fromApiResponse: identifier=$identifier, shortName=$shortName, hasRegistry=$hasRegistry, names=$names');

    final model = json['model'] as String? ?? 'star';
    final registry = hasRegistry ? StarRegistryInfo.fromJson(info) : null;

    return StarInfo(
      found: wasFound,
      model: model,
      kind: skyObjectKindFor(model: model, types: types),
      shortName: shortName,
      names: names,
      modelData: modelData != null
          ? StarModelData.fromJson(
              modelData,
              identifier: identifier,
              shortName: shortName,
              objectType: objectType,
            )
          : null,
      registryInfo: registry,
      isRegistered: hasRegistry,
      // The companion only counts when the registration has a second name
      secondStar: registry != null && registry.hasSecondName
          ? SecondStar.tryParse(json['second_star'])
          : null,
    );
  }

  /// Create from basic star data (when selecting from sky view)
  /// [names] is a list of identifiers like ["NAME Vega", "* alf Lyr", "HIP 91262", "HD 172167"]
  /// [hip] is the direct HIP number from the engine (most reliable)
  factory StarInfo.fromBasicData({
    required String name,
    double? ra,
    double? dec,
    double? magnitude,
    String? spectralType,
    List<String>? names,
    int? hip,
    String? model,
    List<String> types = const [],
    double? distanceAu,
    double? illumination,
  }) {
    final kind = skyObjectKindFor(model: model, types: types);
    final isStar = kind == SkyObjectKind.star;

    // Extract catalog ID - prefer direct HIP if available
    String catalogId = '';
    if (hip != null) {
      catalogId = 'HIP$hip';
    } else if (names != null) {
      for (final n in names) {
        if (n.startsWith('HIP ') || n.startsWith('HIP')) {
          catalogId = n.replaceAll(' ', ''); // Normalize to HIP91262
          break;
        }
      }
      if (catalogId.isEmpty) {
        for (final n in names) {
          if (n.startsWith('HD ') || n.startsWith('HD')) {
            catalogId = n.replaceAll(' ', '');
            break;
          }
        }
      }
    }

    return StarInfo(
      found: true,
      model: model ?? 'star',
      kind: kind,
      shortName: name,
      names: names ?? [],
      modelData: StarModelData(
        identifier: catalogId, // Use HIP/HD as identifier, not the display name
        shortName: name,
        spectralType: spectralType ?? '',
        declination: dec ?? 0,
        rightAscension: ra ?? 0,
        j2000Dec: dec != null ? _formatDec(dec) : '',
        j2000Ra: ra != null ? _formatRa(ra) : '',
        vMagnitude: magnitude,
        objectType: isStar ? 'Star' : '',
        isDoubleOrMultiple: false,
        // Stars get their distance from the registry's parallax instead
        distanceAu: isStar ? null : distanceAu,
        illumination: isStar ? null : illumination,
      ),
      isRegistered: false,
    );
  }

  static String _formatRa(double ra) {
    // Convert RA from degrees to hours, minutes, seconds
    final hours = ra / 15.0;
    final h = hours.floor();
    final m = ((hours - h) * 60).floor();
    final s = ((hours - h) * 60 - m) * 60;
    return '${h.toString().padLeft(2, '0')}h ${m.toString().padLeft(2, '0')}m ${s.toStringAsFixed(1)}s';
  }

  static String _formatDec(double dec) {
    // Convert Dec from degrees to degrees, arcminutes, arcseconds
    final sign = dec >= 0 ? '+' : '-';
    final absDec = dec.abs();
    final d = absDec.floor();
    final m = ((absDec - d) * 60).floor();
    final s = ((absDec - d) * 60 - m) * 60;
    return '$sign${d.toString().padLeft(2, '0')}° ${m.toString().padLeft(2, '0')}\' ${s.toStringAsFixed(1)}"';
  }

  /// Get the best search query for this star.
  /// For registered stars, returns the registration number (e.g., "9736-58577-3012084")
  /// which allows the API to return full coordinate data for createObj().
  /// For unregistered stars, returns the catalog identifier (e.g., "HIP 90156").
  String get searchQuery {
    // For registered stars, prefer registration number - this allows the
    // ?RN= endpoint to return coordinates for stars not in local catalog
    if (isRegistered &&
        registryInfo != null &&
        registryInfo!.registrationNumber.isNotEmpty) {
      return registryInfo!.registrationNumber;
    }
    // Fallback to catalog identifier
    return modelData?.searchIdentifier ?? shortName;
  }
}

/// Service for fetching star information
class StarRegistryService {
  static const String _baseUrlDefault =
      'https://registry-api.celestial-register.com/';
  static const String _baseUrlCn =
      'https://registry-api.star-registration.com.cn/';

  static String get _baseUrl {
    final languageCode =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    if (languageCode.toLowerCase().startsWith('zh')) {
      return _baseUrlCn;
    }
    return _baseUrlDefault;
  }

  /// Headers for registry requests. A browser must not be asked to send a
  /// custom User-Agent: Safari and Firefox then make a CORS preflight, which
  /// the registry answers without CORS headers, so the lookup fails there.
  static const Map<String, String> _headers =
      kIsWeb ? {} : {'User-Agent': 'StellariumFlutter/1.0'};

  /// Check if query looks like a registration number
  static bool isRegistrationNumber(String query) {
    // Registration numbers can be in various formats:
    // - "3100-14778-5153771" (standard format)
    // - "72BB9B7D3" (alphanumeric ID)
    // - Any alphanumeric string with optional dashes
    final trimmed = query.trim();
    if (trimmed.isEmpty) return false;

    // If it contains only letters (like "Polaris"), it's a star name, not a registration
    if (RegExp(r'^[a-zA-Z]+$').hasMatch(trimmed)) {
      return false;
    }

    // If it looks like a star name with spaces (like "Alpha Centauri"), it's not a registration
    if (trimmed.contains(' ') && RegExp(r'^[a-zA-Z\s]+$').hasMatch(trimmed)) {
      return false;
    }

    // Otherwise, if it contains digits and is alphanumeric (with optional dashes/spaces),
    // treat it as a registration number
    if (RegExp(r'\d').hasMatch(trimmed)) {
      return true;
    }

    return false;
  }

  static String? _lastNumber;
  static String? _lastBody;

  /// The registry's answer to the most recent lookup of [registrationNumber],
  /// as received. Handed to the sky view so it points at the very star the
  /// info sheet shows instead of looking the number up a second time.
  static String? lastAnswerFor(String registrationNumber) =>
      _lastNumber == registrationNumber.trim() ? _lastBody : null;

  /// Search for a star by registration number
  static Future<StarInfo?> searchByRegistrationNumber(
      String registrationNumber) async {
    try {
      final url = Uri.parse(
          '$_baseUrl?RN=${Uri.encodeComponent(registrationNumber.trim())}');
      final response = await http.get(url, headers: _headers);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        _lastNumber = registrationNumber.trim();
        _lastBody = response.body;
        return StarInfo.fromApiResponse(json);
      }
      return null;
    } catch (e) {
      debugPrint('Star registry search error: $e');
      return null;
    }
  }

  /// Search for a star by name (e.g., "HIP 14778", "Polaris")
  /// Pass [validIdentifiers] to validate the result matches the expected star
  static Future<StarInfo?> searchByName(String name,
      {List<String>? validIdentifiers}) async {
    try {
      // Clean up the name - remove Stellarium prefixes like "NAME ", "* ", etc.
      String cleanName = name.trim();
      if (cleanName.startsWith('NAME ')) {
        cleanName = cleanName.substring(5);
      } else if (cleanName.startsWith('* ')) {
        cleanName = cleanName.substring(2);
      }

      // Remove spaces from catalog identifiers (API expects HIP746 not HIP 746)
      if (cleanName.startsWith('HIP ') ||
          cleanName.startsWith('HD ') ||
          cleanName.startsWith('HR ') ||
          cleanName.startsWith('SAO ') ||
          cleanName.startsWith('TYC ') ||
          cleanName.startsWith('BD ') ||
          cleanName.startsWith('FK ') ||
          cleanName.startsWith('GJ ')) {
        cleanName = cleanName.replaceAll(' ', '');
      }

      final url =
          Uri.parse('${_baseUrl}search?name=${Uri.encodeComponent(cleanName)}');
      debugPrint('Star registry API call: $url');
      final response = await http.get(url, headers: _headers);

      debugPrint('Star registry API response status: ${response.statusCode}');
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        debugPrint('Star registry API response: $decoded');
        // API may return an array of results or a single object
        Map<String, dynamic>? json;
        if (decoded is List && decoded.isNotEmpty) {
          json = decoded[0] as Map<String, dynamic>;
          debugPrint('Star registry API first result: $json');
        } else if (decoded is Map<String, dynamic>) {
          json = decoded;
        }

        if (json != null) {
          // Validate the result matches the expected star if identifiers provided
          if (validIdentifiers != null && validIdentifiers.isNotEmpty) {
            final resultNames =
                (json['names'] as List<dynamic>?)?.cast<String>() ?? [];
            final resultMatch = json['match'] as String?;
            final resultShortName = json['short_name'] as String?;

            // Normalize for comparison (lowercase, no spaces)
            String normalize(String s) => s.toLowerCase().replaceAll(' ', '');
            final normalizedValid = validIdentifiers.map(normalize).toSet();

            // Check if any result identifier matches any valid identifier
            bool isValidMatch = false;
            for (final resultName in resultNames) {
              if (normalizedValid.contains(normalize(resultName))) {
                isValidMatch = true;
                break;
              }
            }
            if (!isValidMatch && resultMatch != null) {
              isValidMatch = normalizedValid.contains(normalize(resultMatch));
            }
            if (!isValidMatch && resultShortName != null) {
              isValidMatch =
                  normalizedValid.contains(normalize(resultShortName));
            }

            if (!isValidMatch) {
              debugPrint(
                  'Star registry result rejected - no matching identifier. Result names: $resultNames, Expected: $validIdentifiers');
              return null;
            }
          }

          return StarInfo.fromApiResponse(json);
        }
      }
      return null;
    } catch (e) {
      debugPrint('Star registry search by name error: $e');
      return null;
    }
  }
}

/// Tooltip data for quick stats
class _TooltipData {
  final String id;
  final String title;
  final String content;

  _TooltipData({required this.id, required this.title, required this.content});
}

/// Skeleton shimmer effect widget
class _SkeletonBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const _SkeletonBox({
    required this.width,
    required this.height,
    this.borderRadius = 6,
  });

  @override
  State<_SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<_SkeletonBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.white.withValues(alpha: 0.05),
                Colors.white.withValues(alpha: 0.12),
                Colors.white.withValues(alpha: 0.05),
              ],
              stops: [
                (_animation.value - 0.3).clamp(0.0, 1.0),
                _animation.value.clamp(0.0, 1.0),
                (_animation.value + 0.3).clamp(0.0, 1.0),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Bottom sheet to display star information
class StarInfoBottomSheet extends StatefulWidget {
  final StarInfo starInfo;
  final Future<StarInfo?>? registryFuture;
  final VoidCallback? onPointAt;
  final VoidCallback? onClose;
  final VoidCallback? onNameStar;
  final void Function(String effectiveName)? onViewIn3D;
  final void Function(bool enabled)? onToggleStarTrack;
  final bool starTrackEnabled;

  /// Wide-window form: a floating card that shows a short summary first and
  /// the full details on request, instead of a full-width sheet.
  final bool compact;

  const StarInfoBottomSheet({
    super.key,
    required this.starInfo,
    this.registryFuture,
    this.onPointAt,
    this.onClose,
    this.onNameStar,
    this.onViewIn3D,
    this.onToggleStarTrack,
    this.starTrackEnabled = false,
    this.compact = false,
  });

  @override
  State<StarInfoBottomSheet> createState() => _StarInfoBottomSheetState();
}

class _StarInfoBottomSheetState extends State<StarInfoBottomSheet> {
  String? _feedbackMessage;
  bool _isLoadingRegistry = false;
  StarInfo? _registryInfo;
  bool _notificationsEnabled = false;
  VisibilityInfo? _visibilityInfo;
  bool _isLoadingVisibility = false;
  _TooltipData? _activeTooltip;

  /// Whether the compact card shows the full details instead of the summary.
  bool _detailsExpanded = false;

  /// Translates the visibility status text based on the status enum
  String _getTranslatedStatusText(
      BuildContext context, VisibilityInfo visibility) {
    final l10n = AppLocalizations.of(context)!;
    switch (visibility.status) {
      case VisibilityStatus.neverVisible:
        return l10n.visibilityStatusNeverVisible;
      case VisibilityStatus.visibleNow:
        return l10n.visibilityStatusVisibleNow;
      case VisibilityStatus.waitForDark:
        return l10n.visibilityStatusWaitForDark;
      case VisibilityStatus.belowHorizon:
        return l10n.visibilityStatusBelowHorizon;
      case VisibilityStatus.visibleLater:
        // For visibleLater, we need to determine if it's tonight, tomorrow, or days away
        if (visibility.startTime != null) {
          final now = DateTime.now();
          final diff = visibility.startTime!.difference(now);
          final timeStr = visibility.startTimeStr ?? '';
          if (visibility.startTime!.day == now.day) {
            return l10n.visibilityStatusTonight(timeStr);
          } else if (diff.inHours < 24) {
            return l10n.visibilityStatusTomorrow(timeStr);
          } else {
            return l10n.visibilityStatusInDays(diff.inDays, diff.inHours % 24);
          }
        }
        return visibility.statusText; // Fallback to original
    }
  }

  @override
  void initState() {
    super.initState();
    SavedStarsService.instance.addListener(_onServiceChanged);
    // Ensure service is loaded
    SavedStarsService.instance.load();
    // Start loading registry data if future is provided
    _loadRegistryData();
    // Load notification preference and visibility info
    _loadNotificationPreference();
    _loadVisibilityInfo();
  }

  Future<void> _loadNotificationPreference() async {
    final starId = _getStarId();
    // Only load saved preference if star is saved, otherwise default to false
    if (_isSaved) {
      final enabled =
          await NotificationPreferences.getStarNotificationEnabled(starId);
      if (mounted) {
        setState(() {
          _notificationsEnabled = enabled;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _notificationsEnabled = false;
        });
      }
    }
  }

  /// Parse a J2000 right-ascension string ("HH MM SS.s") to degrees.
  /// Returns null if it can't be parsed.
  static double? _parseJ2000RaToDeg(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    final parts = t.split(RegExp(r'[\s:hms]+')).where((p) => p.isNotEmpty).toList();
    if (parts.length < 2) return null;
    final h = double.tryParse(parts[0]);
    final m = double.tryParse(parts[1]);
    final sec = parts.length > 2 ? (double.tryParse(parts[2]) ?? 0) : 0;
    if (h == null || m == null) return null;
    return (h + m / 60 + sec / 3600) * 15.0; // hours -> degrees
  }

  /// Parse a J2000 declination string ("+DD MM SS.s") to degrees.
  /// Returns null if it can't be parsed.
  static double? _parseJ2000DecToDeg(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    final sign = t.startsWith('-') ? -1.0 : 1.0;
    final parts = t
        .replaceFirst(RegExp(r'^[+-]'), '')
        .split(RegExp(r'[\s:dms°′″]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length < 2) return null;
    final d = double.tryParse(parts[0]);
    final m = double.tryParse(parts[1]);
    final sec = parts.length > 2 ? (double.tryParse(parts[2]) ?? 0) : 0;
    if (d == null || m == null) return null;
    return sign * (d + m / 60 + sec / 3600);
  }

  /// Resolve usable equatorial coordinates (raDeg, decDeg) from any available
  /// source. The registry data (which always carries coordinates) is preferred,
  /// then the initial selection data. For each source we use the decimal values
  /// when present and otherwise fall back to parsing the J2000 strings — some
  /// registry records only populate the J2000 strings, and engine selections can
  /// arrive without a declination, which previously left visibility blank.
  (double, double)? _resolveStarCoordinates() {
    for (final md in [_registryInfo?.modelData, widget.starInfo.modelData]) {
      if (md == null) continue;
      if (md.rightAscension != 0 || md.declination != 0) {
        return (md.rightAscension, md.declination);
      }
      final ra = _parseJ2000RaToDeg(md.j2000Ra);
      final dec = _parseJ2000DecToDeg(md.j2000Dec);
      if (ra != null && dec != null) return (ra, dec);
    }
    return null;
  }

  Future<void> _loadVisibilityInfo() async {
    // "Visible tonight" makes no sense for the Sun
    if (_kind == SkyObjectKind.sun) return;

    final coords = _resolveStarCoordinates();
    if (coords == null) {
      final rmd = _registryInfo?.modelData;
      final wmd = widget.starInfo.modelData;
      debugPrint('[VIS] no usable coords -> section hidden. '
          'registryMD=${rmd == null ? 'null' : '${rmd.rightAscension},${rmd.declination} j2000="${rmd.j2000Ra}"/"${rmd.j2000Dec}"'}, '
          'widgetMD=${wmd == null ? 'null' : '${wmd.rightAscension},${wmd.declination} j2000="${wmd.j2000Ra}"/"${wmd.j2000Dec}"'}');
      return;
    }

    setState(() {
      _isLoadingVisibility = true;
    });

    try {
      // Get location with default fallback (never returns null)
      final location = await OnboardingService.getUserLocationOrDefault();

      // Use the shared visibility info helper for consistent calculations
      final visibility = StarVisibility.getVisibilityInfo(
        starRaDeg: coords.$1,
        starDecDeg: coords.$2,
        latitudeDeg: location.latitude,
        longitudeDeg: location.longitude,
      );

      if (mounted) {
        setState(() {
          _isLoadingVisibility = false;
          _visibilityInfo = visibility;
        });
      }
    } catch (e) {
      debugPrint('Error loading visibility info: $e');
      if (mounted) {
        setState(() {
          _isLoadingVisibility = false;
        });
      }
    }
  }

  Future<void> _toggleNotifications() async {
    final starId = _getStarId();
    final newValue = !_notificationsEnabled;

    // Track notification toggle
    AnalyticsService.instance.logStarNotificationToggle(
      starName: widget.starInfo.shortName,
      enabled: newValue,
    );

    setState(() {
      _notificationsEnabled = newValue;
    });

    // If enabling notifications and star is not saved, auto-save it
    if (newValue && !_isSaved) {
      final modelData = widget.starInfo.modelData;
      final registryInfo = widget.starInfo.registryInfo;

      final star = SavedStar(
        id: starId,
        displayName: _cleanStarName(
            widget.starInfo.isRegistered && registryInfo != null
                ? registryInfo.displayName
                : (modelData?.shortName ?? widget.starInfo.shortName)),
        scientificName: modelData?.identifier,
        registrationNumber: registryInfo?.registrationNumber,
        ra: modelData?.rightAscension,
        dec: modelData?.declination,
        magnitude: modelData?.vMagnitude,
        notificationsEnabled: true,
        firstName: registryInfo?.nameA,
        secondName: registryInfo?.nameB,
        secondRa: widget.starInfo.secondStar?.rightAscension,
        secondDec: widget.starInfo.secondStar?.declination,
        secondSeparation: widget.starInfo.secondStar?.separation,
      );

      await SavedStarsService.instance.saveStar(star);

      if (mounted) {
        setState(() {
          _feedbackMessage = AppLocalizations.of(context)!.savedToMyStars;
        });

        // Clear feedback message after 2 seconds
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            setState(() {
              _feedbackMessage = null;
            });
          }
        });
      }
    }

    await NotificationPreferences.setStarNotificationEnabled(starId, newValue);

    // Sync to Firestore - Firebase Cloud Functions handles notification scheduling
    await FirestoreSyncService.instance
        .updateStarNotificationPreference(starId, newValue);
  }

  Future<void> _loadRegistryData() async {
    if (widget.registryFuture != null) {
      setState(() {
        _isLoadingRegistry = true;
      });
      try {
        final result = await widget.registryFuture;
        if (mounted && result != null && result.found) {
          setState(() {
            _registryInfo = result;
            _isLoadingRegistry = false;
          });
          // Registry data carries full coordinates and is preferred by
          // _resolveStarCoordinates(), so (re)compute visibility now that it's
          // available. This recovers the case where the initial selection had
          // partial/missing coordinates (e.g. an engine selection with no
          // declination, or a skySource without model_data).
          _loadVisibilityInfo();
        } else if (mounted) {
          setState(() {
            _isLoadingRegistry = false;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoadingRegistry = false;
          });
        }
      }
    }
  }

  /// Get the effective star info (registry data if available, otherwise basic)
  StarInfo get _effectiveStarInfo => _registryInfo ?? widget.starInfo;

  /// Kind of object shown (star, planet, moon, ...), as selected in the sky
  SkyObjectKind get _kind => widget.starInfo.kind;

  /// Icon standing for the kind of object in the sheet header
  IconData get _kindIcon {
    switch (_kind) {
      case SkyObjectKind.planet:
        return Icons.public;
      case SkyObjectKind.moon:
        return Icons.nightlight_round;
      case SkyObjectKind.sun:
        return Icons.wb_sunny_rounded;
      case SkyObjectKind.star:
      case SkyObjectKind.other:
        return Icons.star_rounded;
    }
  }

  /// Label of the "point at" button, worded for the kind of object
  String _pointAtLabel(AppLocalizations l10n) {
    switch (_kind) {
      case SkyObjectKind.star:
        return l10n.pointAtStar;
      case SkyObjectKind.planet:
        return l10n.pointAtPlanet;
      case SkyObjectKind.moon:
        return l10n.pointAtMoon;
      case SkyObjectKind.sun:
        return l10n.pointAtSun;
      case SkyObjectKind.other:
        return l10n.pointAtObject;
    }
  }

  /// Subtitle of the visibility alert toggle, worded for the kind of object
  String _alertSubtitle(AppLocalizations l10n) {
    switch (_kind) {
      case SkyObjectKind.star:
        return l10n.notificationAlertSubtitle;
      case SkyObjectKind.planet:
        return l10n.notificationAlertSubtitlePlanet;
      case SkyObjectKind.moon:
      case SkyObjectKind.sun:
      case SkyObjectKind.other:
        return l10n.notificationAlertSubtitleObject;
    }
  }

  /// Distance of a solar system object: AU, or km when it is as close as a moon
  static String _formatDistanceAu(double au) {
    if (au < 0.01) return '${(au * 149597870.7).round()} km';
    return '${au.toStringAsFixed(2)} AU';
  }

  static String _formatIllumination(double fraction) =>
      '${(fraction.clamp(0.0, 1.0) * 100).round()}%';

  /// Offer to name the object only when it is an unregistered star - never
  /// for planets or other non-star objects.
  bool get _canOfferNaming =>
      widget.onNameStar != null &&
      widget.starInfo.isStar &&
      _effectiveStarInfo.isStar &&
      !_effectiveStarInfo.isRegistered;

  @override
  void dispose() {
    SavedStarsService.instance.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) {
      // Reload notification preference when saved state changes
      _loadNotificationPreference();
      setState(() {
        // Trigger rebuild to refresh _isSaved getter
      });
    }
  }

  /// Check if this star is saved - always reads fresh from service
  bool get _isSaved => _savedEntry != null;

  /// The saved entry matching this star, if any
  SavedStar? get _savedEntry {
    final service = SavedStarsService.instance;
    if (!service.isLoaded) return null;

    final starInfo = _effectiveStarInfo;
    final id = _getStarId();
    final scientificName = starInfo.modelData?.identifier;
    final shortName = starInfo.shortName;

    // Check by ID
    final byId = service.findById(id);
    if (byId != null) return byId;

    // Check by scientific name
    if (scientificName != null && scientificName.isNotEmpty) {
      final byName = service.findByScientificName(scientificName);
      if (byName != null) return byName;
    }

    // Check by HIP identifier (most reliable for matching)
    final hipId = starInfo.hipIdentifier;
    if (hipId != null) {
      // Check if any saved star has this HIP
      for (final saved in service.savedStars) {
        final savedHip = _extractHip(saved.id) ?? _extractHip(saved.scientificName ?? '');
        final currentHip = _extractHip(hipId);
        if (savedHip != null && currentHip != null && savedHip == currentHip) {
          return saved;
        }
      }
    }

    // Check by short name as last resort
    return service.findByScientificName(shortName);
  }

  /// Extract HIP number from string like "HIP90156" or "HIP 90156"
  int? _extractHip(String s) {
    final match = RegExp(r'HIP\s*(\d+)', caseSensitive: false).firstMatch(s);
    return match != null ? int.tryParse(match.group(1)!) : null;
  }

  String _getStarId() {
    final starInfo = _effectiveStarInfo;
    // Use scientific identifier as primary ID for consistency
    // This matches the ID used in home_screen.dart when auto-saving
    if (starInfo.modelData?.identifier != null &&
        starInfo.modelData!.identifier.isNotEmpty) {
      return starInfo.modelData!.identifier;
    }
    // Fallback to registration number or short name
    if (starInfo.registryInfo?.registrationNumber != null &&
        starInfo.registryInfo!.registrationNumber.isNotEmpty) {
      return starInfo.registryInfo!.registrationNumber;
    }
    return starInfo.shortName;
  }

  Future<void> _toggleSave() async {
    final starInfo = _effectiveStarInfo;
    final modelData = starInfo.modelData;
    final registryInfo = starInfo.registryInfo;

    final star = SavedStar(
      id: _getStarId(),
      displayName: starInfo.isRegistered && registryInfo != null
          ? registryInfo.displayName
          : (modelData?.shortName ?? starInfo.shortName),
      scientificName: modelData?.identifier,
      registrationNumber: registryInfo?.registrationNumber,
      ra: modelData?.rightAscension,
      dec: modelData?.declination,
      magnitude: modelData?.vMagnitude,
      firstName: registryInfo?.nameA,
      secondName: registryInfo?.nameB,
      secondRa: starInfo.secondStar?.rightAscension,
      secondDec: starInfo.secondStar?.declination,
      secondSeparation: starInfo.secondStar?.separation,
    );

    final service = SavedStarsService.instance;
    final nowSaved = await service.toggleStar(star);

    // Track save/remove action
    if (nowSaved) {
      AnalyticsService.instance.logStarSave(starName: star.displayName);
    } else {
      AnalyticsService.instance.logStarRemove(starName: star.displayName);
    }

    // Service notifies listeners, which triggers setState
    // Just update the feedback message
    if (mounted) {
      setState(() {
        _feedbackMessage = nowSaved
            ? AppLocalizations.of(context)!.savedToMyStars
            : AppLocalizations.of(context)!.removedFromMyStars;
      });

      // Clear feedback message after 2 seconds
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _feedbackMessage = null;
          });
        }
      });
    }
  }

  // Color constants matching the React design
  static const Color _accentCyan = Color(0xFF22D3EE);
  static const Color _accentEmerald = Color(0xFF34D399);
  static const Color _accentPurple = Color(0xFFA78BFA);
  static const Color _goldColor = Color(0xFFFBBF24);
  static const Color _slateBackground = Color(0xFF0F172A);

  void _handleStatTap(String id, String title, String content) {
    setState(() {
      if (_activeTooltip?.id == id) {
        _activeTooltip = null;
      } else {
        _activeTooltip = _TooltipData(id: id, title: title, content: content);
        // Auto-dismiss after 6 seconds
        Future.delayed(const Duration(seconds: 6), () {
          if (mounted && _activeTooltip?.id == id) {
            setState(() {
              _activeTooltip = null;
            });
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) return _buildCompactCard(context);

    final modelData = _effectiveStarInfo.modelData;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: _slateBackground.withValues(alpha: 0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
          left: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
          right: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 40,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header Section (Sticky)
          _buildHeader(context, modelData),

          // Scrollable Content
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + bottomPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _buildDetailSections(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Everything below the header: stats, registration, visibility,
  /// coordinates and the action buttons.
  List<Widget> _buildDetailSections(BuildContext context) {
    final starInfo = _effectiveStarInfo;
    final modelData = starInfo.modelData;
    final registryInfo = starInfo.registryInfo;

    return [
      // Show skeleton or actual content based on loading state
      if (_isLoadingRegistry) ...[
        // Skeleton Quick Stats Row
        _buildSkeletonQuickStats(),
        const SizedBox(height: 24),

        // Skeleton Registration Card (always show when loading)
        _buildSkeletonRegistrationCard(),
        const SizedBox(height: 20),

        // Skeleton Visibility Card
        _buildSkeletonVisibilityCard(),
        const SizedBox(height: 20),

        // Skeleton Notification Toggle
        _buildSkeletonNotificationToggle(),
        const SizedBox(height: 20),

        // Skeleton Coordinates
        _buildSkeletonCoordinates(),
        const SizedBox(height: 16),
      ] else ...[
        // Warning if this saved star was removed from the registry
        if (_savedEntry?.removedFromRegistry == true) ...[
          _buildRemovedFromRegistryCard(context, _savedEntry!),
          const SizedBox(height: 20),
        ],

        // Both stars of a binary pair with two names. First thing in the
        // sheet, so it is obvious that two stars were named.
        if (starInfo.isRegistered &&
            registryInfo != null &&
            registryInfo.hasSecondName) ...[
          _buildBinaryPairCard(
              context, registryInfo, modelData, starInfo.secondStar),
          const SizedBox(height: 20),
        ],

        // Quick Stats Row
        if (modelData != null) ...[
          _buildQuickStatsRow(context, modelData),
          const SizedBox(height: 24),
        ],

        // Registration info (if registered)
        if (starInfo.isRegistered && registryInfo != null) ...[
          _buildRegistrationCardNew(context, registryInfo),
          const SizedBox(height: 20),
        ],

        // "Name this star" button (if not registered and not loading)
        if (_canOfferNaming) ...[
          _buildNameStarCard(context),
          const SizedBox(height: 20),
        ],

        // Visibility section (show if we have visibility data)
        if (_visibilityInfo != null || _isLoadingVisibility) ...[
          _buildVisibilityCardNew(context),
          const SizedBox(height: 20),
        ],

        // Notification Toggle
        if (modelData != null &&
            (modelData.rightAscension != 0 ||
                modelData.declination != 0)) ...[
          _buildNotificationToggle(context),
          const SizedBox(height: 20),
        ],

        // Coordinates section (collapsed into a smaller card)
        if (modelData != null) ...[
          _buildCoordinatesCardNew(context, modelData),
          const SizedBox(height: 16),
        ],
      ],

      // Action Buttons Row
      _buildActionButtons(context),

      // Feedback message
      if (_feedbackMessage != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Center(
            child: Text(
              _feedbackMessage!,
              style: TextStyle(
                color: _isSaved ? _accentEmerald : Colors.orange,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),

      // Bottom padding
      const SizedBox(height: 8),
    ];
  }

  /// The star's display name: the registered name if there is one, otherwise
  /// the cleaned-up catalog name.
  String get _displayName {
    final info = _effectiveStarInfo;
    if (info.isRegistered && info.registryInfo != null) {
      return info.registryInfo!.displayName;
    }
    return _cleanStarName(
        widget.starInfo.modelData?.shortName ?? widget.starInfo.shortName);
  }

  /// Floating card for wide windows. Collapsed, it shows the name, the key
  /// facts and the registration in one strip; expanded, the same sections as
  /// the sheet, scrollable within the height the parent allows.
  Widget _buildCompactCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _slateBackground.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCompactHeader(context),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
            if (_detailsExpanded)
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _buildDetailSections(context),
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                child: _buildCompactSummary(context),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactHeader(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final modelData = _effectiveStarInfo.modelData;

    final facts = <String>[
      if (modelData?.vMagnitude != null)
        '${l10n.magnitude} ${modelData!.vMagnitude!.toStringAsFixed(1)}',
      if (modelData != null && modelData.identifier.isNotEmpty)
        _formatIdentifier(modelData.identifier),
      if (modelData?.distanceLightYears != null)
        '${modelData!.distanceLightYears!.toStringAsFixed(0)} ly',
      if (modelData?.distanceAu != null)
        _formatDistanceAu(modelData!.distanceAu!),
      if (modelData?.illumination != null)
        '${l10n.illumination} ${_formatIllumination(modelData!.illumination!)}',
      if (modelData != null && modelData.spectralType.isNotEmpty)
        modelData.spectralType,
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
              ),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              _kindIcon,
              color: const Color(0xFF1E293B),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: _isLoadingRegistry
                          ? const _SkeletonBox(
                              width: 140, height: 22, borderRadius: 6)
                          : Text(
                              _displayName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.3,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                    const SizedBox(width: 10),
                    _buildSavePill(context),
                  ],
                ),
                if (facts.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    facts.join(' · '),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (!_detailsExpanded && widget.onViewIn3D != null) ...[
            FilledButton(
              onPressed: () => widget.onViewIn3D!(_displayName),
              style: FilledButton.styleFrom(
                backgroundColor: _goldColor,
                foregroundColor: const Color(0xFF1E293B),
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
                textStyle:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              child: Text(l10n.viewStarIn3D),
            ),
            const SizedBox(width: 8),
          ],
          OutlinedButton(
            onPressed: () {
              setState(() {
                _detailsExpanded = !_detailsExpanded;
              });
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
              textStyle:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            child: Text(_detailsExpanded ? l10n.fewerDetails : l10n.allDetails),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: Icon(Icons.close, color: Colors.white.withValues(alpha: 0.7)),
            onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
            splashRadius: 20,
          ),
        ],
      ),
    );
  }

  /// The collapsed body of the compact card: registration (or the offer to
  /// name the star) and tonight's visibility, side by side.
  Widget _buildCompactSummary(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (_isLoadingRegistry) {
      return const Row(
        children: [
          _SkeletonBox(width: 120, height: 34, borderRadius: 6),
          SizedBox(width: 32),
          _SkeletonBox(width: 120, height: 34, borderRadius: 6),
          SizedBox(width: 32),
          _SkeletonBox(width: 150, height: 34, borderRadius: 6),
        ],
      );
    }

    final starInfo = _effectiveStarInfo;
    final registryInfo = starInfo.registryInfo;
    final visibility = _visibilityInfo;
    final removed = _savedEntry?.removedFromRegistry == true;

    final fields = <Widget>[
      if (starInfo.isRegistered && registryInfo != null) ...[
        _buildCompactField(l10n.registeredTo, registryInfo.displayName),
        _buildCompactField(
            l10n.registrationDate, registryInfo.registrationDate),
        _buildCompactField(
            l10n.registrationNumber, registryInfo.registrationNumber,
            tabular: true),
        if (registryInfo.register.isNotEmpty)
          _buildCompactField(l10n.registry, registryInfo.register,
              valueColor: _accentEmerald),
      ],
      if (visibility != null)
        _buildCompactField(
          l10n.visibilityLabel,
          _getTranslatedStatusText(context, visibility),
          valueColor: visibility.isCurrentlyVisible ? _accentEmerald : null,
        ),
    ];

    final offerNaming =
        _canOfferNaming && !removed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (removed) ...[
          _buildRemovedFromRegistryCard(context, _savedEntry!),
          if (fields.isNotEmpty) const SizedBox(height: 14),
        ],
        if (offerNaming)
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 32,
                  runSpacing: 12,
                  children: [
                    _buildCompactField(
                        l10n.starNotYetNamed, l10n.giveUniqueNameHint),
                    ...fields,
                  ],
                ),
              ),
              const SizedBox(width: 16),
              FilledButton.icon(
                onPressed: widget.onNameStar,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(l10n.nameThisStar),
                style: FilledButton.styleFrom(
                  backgroundColor: _goldColor,
                  foregroundColor: const Color(0xFF1E293B),
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ],
          )
        else if (fields.isNotEmpty)
          Wrap(spacing: 32, runSpacing: 12, children: fields),
      ],
    );
  }

  Widget _buildCompactField(String label, String value,
      {bool tabular = false, Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
            fontFeatures:
                tabular ? const [FontFeature.tabularFigures()] : null,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, StarModelData? modelData) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 12, 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
      ),
      child: Row(
        children: [
          // Star Icon with glow
          Stack(
            children: [
              // Glow effect
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _goldColor.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: _goldColor.withValues(alpha: 0.4),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              // Icon container
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: _goldColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  _kindIcon,
                  color: const Color(0xFF1E293B),
                  size: 28,
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),

          // Name and Save Button
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: _isLoadingRegistry
                      ? const _SkeletonBox(
                          width: 140, height: 24, borderRadius: 6)
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              // Use registered name if available, otherwise use scientific name
                              _effectiveStarInfo.isRegistered &&
                                      _effectiveStarInfo.registryInfo != null
                                  ? _effectiveStarInfo
                                      .registryInfo!.displayName
                                  : _cleanStarName(
                                      widget.starInfo.modelData?.shortName ??
                                          widget.starInfo.shortName),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.5,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            // A pair with two names says so under its title
                            if (_effectiveStarInfo.isRegistered &&
                                (_effectiveStarInfo
                                        .registryInfo?.hasSecondName ??
                                    false))
                              Text(
                                AppLocalizations.of(context)!.binaryPairTitle,
                                style: const TextStyle(
                                  color: _goldColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                ),
                const SizedBox(width: 12),
                _buildSavePill(context),
              ],
            ),
          ),

          // Close button
          IconButton(
            icon: Icon(Icons.close, color: Colors.white.withValues(alpha: 0.6)),
            onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
            splashRadius: 20,
          ),
        ],
      ),
    );
  }

  /// The Save / Saved pill next to the star's name.
  Widget _buildSavePill(BuildContext context) {
    return GestureDetector(
      onTap: _toggleSave,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _isSaved
              ? _goldColor.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isSaved
                ? _goldColor.withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _isSaved
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              color: _isSaved ? _goldColor : Colors.white60,
              size: 14,
            ),
            const SizedBox(width: 4),
            Text(
              _isSaved
                  ? AppLocalizations.of(context)!.saved
                  : AppLocalizations.of(context)!.save,
              style: TextStyle(
                color: _isSaved ? _goldColor : Colors.white60,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator(String text) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _goldColor,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStatsRow(BuildContext context, StarModelData modelData) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      children: [
        // Stats Row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              // Magnitude Badge
              if (modelData.vMagnitude != null)
                _buildStatBadge(
                  id: 'mag',
                  icon: Icons.visibility_outlined,
                  label: l10n.magnitude,
                  value: modelData.vMagnitude!.toStringAsFixed(1),
                  tooltipTitle: l10n.magnitude,
                  tooltipContent:
                      'Magnitude ${modelData.vMagnitude!.toStringAsFixed(2)} measures how bright ${_kind == SkyObjectKind.star ? 'the star' : 'it'} appears from Earth. Lower numbers are brighter (e.g., Sirius is -1.46).',
                ),

              // HIP/Catalog ID Badge
              if (modelData.identifier.isNotEmpty) ...[
                const SizedBox(width: 10),
                _buildStatBadge(
                  id: 'hip',
                  icon: Icons.tag,
                  label: null,
                  value: _formatIdentifier(modelData.identifier),
                  tooltipTitle: l10n.catalogId,
                  tooltipContent:
                      '${_formatIdentifier(modelData.identifier)} is the identifier for this star in the Hipparcos catalog, a high-precision scientific star catalog.',
                  isMono: true,
                ),
              ],

              // Distance Badge
              if (modelData.distanceLightYears != null) ...[
                const SizedBox(width: 10),
                _buildStatBadge(
                  id: 'dist',
                  icon: Icons.straighten,
                  label: null,
                  value:
                      '${modelData.distanceLightYears!.toStringAsFixed(0)} ly',
                  tooltipTitle: AppLocalizations.of(context)!.distance,
                  tooltipContent:
                      'The distance from Earth. Light from this star takes ${modelData.distanceLightYears!.toStringAsFixed(0)} years to reach us.',
                ),
              ],

              // Distance Badge for solar system objects
              if (modelData.distanceAu != null) ...[
                const SizedBox(width: 10),
                _buildStatBadge(
                  id: 'dist_au',
                  icon: Icons.straighten,
                  label: null,
                  value: _formatDistanceAu(modelData.distanceAu!),
                  tooltipTitle: l10n.distance,
                  tooltipContent:
                      'The current distance from Earth. 1 AU is the average distance between Earth and the Sun, about 150 million km.',
                ),
              ],

              // Illumination Badge for planets and moons
              if (modelData.illumination != null) ...[
                const SizedBox(width: 10),
                _buildStatBadge(
                  id: 'illum',
                  icon: Icons.brightness_medium_outlined,
                  label: l10n.illumination,
                  value: _formatIllumination(modelData.illumination!),
                  tooltipTitle: l10n.illumination,
                  tooltipContent:
                      'The share of the visible disc that is lit by the Sun right now, as seen from Earth.',
                ),
              ],

              // Spectral Type Badge
              if (modelData.spectralType.isNotEmpty) ...[
                const SizedBox(width: 10),
                _buildStatBadge(
                  id: 'spect',
                  icon: Icons.thermostat_outlined,
                  label: null,
                  value: modelData.spectralType,
                  tooltipTitle: l10n.spectralType,
                  tooltipContent:
                      'The spectral type ${modelData.spectralType} indicates the star\'s temperature and chemical composition.',
                  isMono: true,
                ),
              ],
            ],
          ),
        ),

        // Tooltip Overlay
        if (_activeTooltip != null) _buildTooltipOverlay(),
      ],
    );
  }

  Widget _buildStatBadge({
    required String id,
    required IconData icon,
    String? label,
    required String value,
    required String tooltipTitle,
    required String tooltipContent,
    bool isMono = false,
  }) {
    final isActive = _activeTooltip?.id == id;

    return GestureDetector(
      onTap: () => _handleStatTap(id, tooltipTitle, tooltipContent),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive
                ? Colors.white.withValues(alpha: 0.25)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white54),
            if (label != null) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                ),
              ),
            ],
            const SizedBox(width: 6),
            Text(
              value,
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: isMono ? 'monospace' : null,
                letterSpacing: isMono ? -0.5 : 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTooltipOverlay() {
    return AnimatedOpacity(
      opacity: _activeTooltip != null ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      child: Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B).withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _accentCyan.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.info_outline, size: 16, color: _accentCyan),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _activeTooltip!.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _activeTooltip!.content,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _activeTooltip = null),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close,
                  size: 14,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegistrationCardNew(
      BuildContext context, StarRegistryInfo info) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _accentEmerald.withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _accentEmerald.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.star_rounded, size: 12, color: _accentEmerald),
              const SizedBox(width: 8),
              Text(
                l10n.registration.toUpperCase(),
                style: TextStyle(
                  color: _accentEmerald,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Info rows
          _buildInfoRowNew(
              Icons.person_outline, l10n.registeredTo, info.displayName),
          const SizedBox(height: 12),
          _buildInfoRowNew(Icons.calendar_today_outlined, l10n.registrationDate,
              info.registrationDate),
          const SizedBox(height: 12),
          _buildInfoRowNew(
              Icons.tag, l10n.registrationNumber, info.registrationNumber,
              isMono: true),
          if (info.register.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildInfoRowNew(Icons.language, l10n.registry, info.register,
                isLink: true),
          ],
        ],
      ),
    );
  }

  /// Both stars of a binary pair with two names: each star's name, position
  /// and brightness, and how far apart they are. The companion's data is
  /// only shown when the registry knows it.
  Widget _buildBinaryPairCard(BuildContext context, StarRegistryInfo info,
      StarModelData? starA, SecondStar? starB) {
    final l10n = AppLocalizations.of(context)!;
    final separation = starB?.separation;

    String? coords(String ra, String dec) =>
        ra.isNotEmpty && dec.isNotEmpty ? '$ra  ·  $dec' : null;
    String? mag(double? v) =>
        v != null ? '${l10n.magnitude} ${v.toStringAsFixed(1)}' : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _goldColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 12, color: _goldColor),
              const SizedBox(width: 8),
              Text(
                l10n.binaryPairTitle.toUpperCase(),
                style: const TextStyle(
                  color: _goldColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.binaryPairTwoNames,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          BinaryPairDiagram(
            nameA: info.nameA ?? info.name,
            nameB: info.nameB ?? '',
            positionAngle: starB?.positionAngle,
            magnitudeA: starA?.vMagnitude,
            magnitudeB: starB?.vMagnitude,
            color: _goldColor,
          ),
          _buildPairStarRow(
            l10n.binaryPairStarA,
            info.nameA ?? info.name,
            coords(starA?.j2000Ra ?? '', starA?.j2000Dec ?? ''),
            mag(starA?.vMagnitude),
          ),
          const SizedBox(height: 12),
          _buildPairStarRow(
            l10n.binaryPairStarB,
            info.nameB ?? '',
            coords(starB?.j2000Ra ?? '', starB?.j2000Dec ?? ''),
            mag(starB?.vMagnitude),
          ),
          if (separation != null) ...[
            const SizedBox(height: 14),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
            const SizedBox(height: 12),
            Text(
              l10n.binaryPairSeparation.toUpperCase(),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 9,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${info.nameA} – ${info.nameB}: ${formatSeparation(separation)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPairStarRow(
      String label, String name, String? coordinates, String? magnitude) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _slateBackground.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.star_rounded, size: 16, color: _goldColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (coordinates != null) ...[
                const SizedBox(height: 3),
                Text(
                  coordinates,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
              if (magnitude != null) ...[
                const SizedBox(height: 2),
                Text(
                  magnitude,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRowNew(IconData icon, String label, String value,
      {bool isMono = false, bool isLink = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _slateBackground.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: Colors.white54),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: isLink ? _accentEmerald : Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  fontFamily: isMono ? 'monospace' : null,
                  letterSpacing: isMono ? -0.3 : 0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRemovedFromRegistryCard(BuildContext context, SavedStar saved) {
    final l10n = AppLocalizations.of(context)!;
    final reason = saved.removalReason;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orangeAccent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.report_problem_outlined,
              color: Colors.orangeAccent, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.starRemovedFromRegistryTitle,
                  style: const TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.starRemovedFromRegistryMessage(saved.displayName),
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                if (reason != null && reason.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.starRemovalReason(reason),
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameStarCard(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _goldColor.withValues(alpha: 0.12),
            Colors.orange.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _goldColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _goldColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.auto_awesome, color: _goldColor, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.starNotYetNamed,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.giveUniqueNameHint,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: widget.onNameStar,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(l10n.nameThisStar),
            style: ElevatedButton.styleFrom(
              backgroundColor: _goldColor,
              foregroundColor: Colors.black87,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisibilityCardNew(BuildContext context) {
    if (_isLoadingVisibility) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
        ),
        child: _buildLoadingIndicator(
            AppLocalizations.of(context)!.visibilityCalculating),
      );
    }

    final visibility = _visibilityInfo;
    if (visibility == null) return const SizedBox.shrink();

    final isCurrentlyVisible = visibility.isCurrentlyVisible;

    // Calculate visible duration if we have both times
    String? visibleDuration;
    if (visibility.startTime != null && visibility.endTime != null) {
      final duration = visibility.endTime!.difference(visibility.startTime!);
      final hours = duration.inHours;
      final minutes = duration.inMinutes % 60;
      if (hours > 0) {
        visibleDuration = '${hours}h ${minutes}m';
      } else {
        visibleDuration = '${minutes}m';
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _accentCyan.withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _accentCyan.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Compact header with times inline
          Row(
            children: [
              // Left side: Icon and duration info
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _accentCyan.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.visibility_outlined,
                    size: 16, color: _accentCyan),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCurrentlyVisible
                          ? AppLocalizations.of(context)!.visibilityVisibleNow
                          : AppLocalizations.of(context)!.visibilityTonight,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          visibleDuration ??
                              _getTranslatedStatusText(context, visibility),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (visibleDuration != null)
                          Text(
                            AppLocalizations.of(context)!.visibilityVisible,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Right side: Time display
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Rise time
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        isCurrentlyVisible
                            ? AppLocalizations.of(context)!.visibilitySince
                            : AppLocalizations.of(context)!.visibilityFrom,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.35),
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        visibility.startTimeStr == 'Now'
                            ? AppLocalizations.of(context)!.visibilityNow
                            : (visibility.startTimeStr ?? '--:--'),
                        style: TextStyle(
                          color: _accentEmerald,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                  // Divider
                  Container(
                    width: 1,
                    height: 28,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                  // Set time
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppLocalizations.of(context)!.visibilityUntil,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.35),
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        visibility.endTimeStr ?? '--:--',
                        style: const TextStyle(
                          color: Color(0xFFF87171),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Show 24h Sky Path button
          if (widget.onToggleStarTrack != null) ...[
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () =>
                  widget.onToggleStarTrack?.call(!widget.starTrackEnabled),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _slateBackground.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _accentCyan.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.starTrackEnabled
                          ? Icons.visibility_off_outlined
                          : Icons.timeline,
                      size: 14,
                      color: _accentCyan,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.starTrackEnabled
                          ? AppLocalizations.of(context)!.hideStarPath
                          : AppLocalizations.of(context)!.showStarPath,
                      style: TextStyle(
                        color: _accentCyan,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotificationToggle(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _notificationsEnabled
                  ? _accentPurple
                  : _accentPurple.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _notificationsEnabled
                  ? Icons.notifications_active
                  : Icons.notifications_outlined,
              color: _notificationsEnabled ? Colors.white : _accentPurple,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.notificationAlertTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  _alertSubtitle(AppLocalizations.of(context)!),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _toggleNotifications,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 24,
              decoration: BoxDecoration(
                color: _notificationsEnabled
                    ? _accentPurple
                    : const Color(0xFF334155),
                borderRadius: BorderRadius.circular(12),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: _notificationsEnabled
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoordinatesCardNew(BuildContext context, StarModelData data) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.rightAscension.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.j2000Ra.isNotEmpty
                      ? data.j2000Ra
                      : '${data.rightAscension.toStringAsFixed(4)}°',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 32,
            color: Colors.white.withValues(alpha: 0.08),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.declination.toUpperCase(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.j2000Dec.isNotEmpty
                      ? data.j2000Dec
                      : '${data.declination.toStringAsFixed(4)}°',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Row(
      children: [
        // View in 3D button
        if (widget.onViewIn3D != null) ...[
          Expanded(
            child: _buildActionButton(
              icon: Icons.view_in_ar_outlined,
              label: l10n.viewStarIn3D,
              onTap: () {
                // Pass the effective name (registry name if available)
                final effectiveName = _effectiveStarInfo.isRegistered &&
                        _effectiveStarInfo.registryInfo != null
                    ? _effectiveStarInfo.registryInfo!.displayName
                    : _cleanStarName(widget.starInfo.modelData?.shortName ??
                        widget.starInfo.shortName);
                widget.onViewIn3D!(effectiveName);
              },
              color: _accentPurple,
            ),
          ),
          const SizedBox(width: 12),
        ],
        // Point at button
        if (widget.onPointAt != null)
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: _goldColor.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.onPointAt,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.gps_fixed,
                            size: 18, color: Color(0xFF1E293B)),
                        const SizedBox(width: 8),
                        Text(
                          _pointAtLabel(l10n),
                          style: const TextStyle(
                            color: Color(0xFF1E293B),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Format identifier to add space after prefix (e.g., "HIP14778" -> "HIP 14778")
  String _formatIdentifier(String identifier) {
    // Match patterns like "HIP14778", "HD12345", "TYC1234-5678-1"
    final match = RegExp(r'^([A-Za-z]+)(\d.*)$').firstMatch(identifier);
    if (match != null) {
      return '${match.group(1)} ${match.group(2)}';
    }
    return identifier;
  }

  /// Clean star name by removing Stellarium prefixes like "NAME ", "* ", etc.
  String _cleanStarName(String name) {
    String cleanName = name.trim();
    if (cleanName.startsWith('NAME ')) {
      cleanName = cleanName.substring(5);
    } else if (cleanName.startsWith('* ')) {
      cleanName = cleanName.substring(2);
    }
    return cleanName;
  }

  // ============== SKELETON LOADING WIDGETS ==============

  Widget _buildSkeletonQuickStats() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Row(
        children: [
          _buildSkeletonStatBadge(width: 80),
          const SizedBox(width: 10),
          _buildSkeletonStatBadge(width: 95),
          const SizedBox(width: 10),
          _buildSkeletonStatBadge(width: 70),
          const SizedBox(width: 10),
          _buildSkeletonStatBadge(width: 60),
        ],
      ),
    );
  }

  Widget _buildSkeletonStatBadge({required double width}) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          const _SkeletonBox(width: 14, height: 14, borderRadius: 4),
          const SizedBox(width: 8),
          Expanded(child: _SkeletonBox(width: width - 34, height: 14)),
        ],
      ),
    );
  }

  Widget _buildSkeletonRegistrationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _accentEmerald.withValues(alpha: 0.05),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header skeleton
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              const _SkeletonBox(width: 100, height: 10),
            ],
          ),
          const SizedBox(height: 16),

          // Info rows skeleton
          _buildSkeletonInfoRow(),
          const SizedBox(height: 12),
          _buildSkeletonInfoRow(),
          const SizedBox(height: 12),
          _buildSkeletonInfoRow(width: 140),
          const SizedBox(height: 12),
          _buildSkeletonInfoRow(width: 120),
        ],
      ),
    );
  }

  Widget _buildSkeletonInfoRow({double width = 180}) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Center(
            child: _SkeletonBox(width: 16, height: 16, borderRadius: 4),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SkeletonBox(width: 60, height: 8),
            const SizedBox(height: 4),
            _SkeletonBox(width: width, height: 12),
          ],
        ),
      ],
    );
  }

  Widget _buildSkeletonVisibilityCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _accentCyan.withValues(alpha: 0.05),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          // Icon skeleton
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: _SkeletonBox(width: 16, height: 16, borderRadius: 4),
            ),
          ),
          const SizedBox(width: 12),
          // Duration info skeleton
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SkeletonBox(width: 50, height: 10),
                const SizedBox(height: 4),
                const _SkeletonBox(width: 90, height: 14),
              ],
            ),
          ),
          // Time display skeleton
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const _SkeletonBox(width: 30, height: 8),
                  const SizedBox(height: 4),
                  const _SkeletonBox(width: 45, height: 12),
                ],
              ),
              Container(
                width: 1,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: Colors.white.withValues(alpha: 0.1),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const _SkeletonBox(width: 30, height: 8),
                  const SizedBox(height: 4),
                  const _SkeletonBox(width: 45, height: 12),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonNotificationToggle() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: _SkeletonBox(width: 20, height: 20, borderRadius: 6),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SkeletonBox(width: 100, height: 12),
                const SizedBox(height: 4),
                const _SkeletonBox(width: 150, height: 10),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonCoordinates() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SkeletonBox(width: 80, height: 8),
                const SizedBox(height: 6),
                const _SkeletonBox(width: 100, height: 12),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 32,
            color: Colors.white.withValues(alpha: 0.08),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SkeletonBox(width: 70, height: 8),
                const SizedBox(height: 6),
                const _SkeletonBox(width: 90, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Show star info bottom sheet
/// Returns a Future that completes when the sheet is dismissed
Future<void> showStarInfoSheet(
  BuildContext context,
  StarInfo starInfo, {
  Future<StarInfo?>? registryFuture,
  VoidCallback? onPointAt,
  VoidCallback? onNameStar,
  void Function(String effectiveName)? onViewIn3D,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      expand: false,
      builder: (context, scrollController) => StarInfoBottomSheet(
        starInfo: starInfo,
        registryFuture: registryFuture,
        onPointAt: onPointAt,
        onNameStar: onNameStar,
        onViewIn3D: onViewIn3D,
      ),
    ),
  );
}
