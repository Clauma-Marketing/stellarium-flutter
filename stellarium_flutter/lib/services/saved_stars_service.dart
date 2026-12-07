import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/binary_pair.dart';

/// A saved star entry
class SavedStar {
  final String id; // Unique identifier (e.g., "HIP14778" or registration number)
  final String displayName; // Name to show in the list
  final String? scientificName; // Scientific identifier
  final String? registrationNumber; // Registration number if from registry
  final double? ra; // Right ascension in degrees
  final double? dec; // Declination in degrees
  final double? magnitude;
  final DateTime savedAt;
  final bool notificationsEnabled; // Whether visibility notifications are enabled
  final bool removedFromRegistry; // Registry no longer lists this registration number
  final String? removalReason; // Registry's message when it was removed (e.g. "refund")

  /// Binary pairs with two names: the single names of star A and star B.
  /// [displayName] then holds both, e.g. "Anna & Ben", as the registry sent
  /// it. Null for every other star, including all stars saved before two
  /// names existed. [firstName] is also null for pairs saved by 3.6.7.
  final String? firstName;
  final String? secondName;
  final double? secondRa; // Companion's right ascension in degrees
  final double? secondDec; // Companion's declination in degrees
  final double? secondSeparation; // Distance between the two in arcseconds

  SavedStar({
    required this.id,
    required this.displayName,
    this.scientificName,
    this.registrationNumber,
    this.ra,
    this.dec,
    this.magnitude,
    DateTime? savedAt,
    this.notificationsEnabled = true, // Default: notifications enabled
    this.removedFromRegistry = false,
    this.removalReason,
    this.firstName,
    this.secondName,
    this.secondRa,
    this.secondDec,
    this.secondSeparation,
  }) : savedAt = savedAt ?? DateTime.now();

  /// Create a search query to find this star
  String get searchQuery {
    // If we have a scientific name, format it with space
    if (scientificName != null && scientificName!.isNotEmpty) {
      final match = RegExp(r'^([A-Za-z]+)(\d.*)$').firstMatch(scientificName!);
      if (match != null) {
        return '${match.group(1)} ${match.group(2)}';
      }
      return scientificName!;
    }
    return displayName;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'displayName': displayName,
      'scientificName': scientificName,
      'registrationNumber': registrationNumber,
      'ra': ra,
      'dec': dec,
      'magnitude': magnitude,
      'savedAt': savedAt.toIso8601String(),
      'notificationsEnabled': notificationsEnabled,
      'removedFromRegistry': removedFromRegistry,
      'removalReason': removalReason,
      if (firstName != null) 'firstName': firstName,
      if (secondName != null) 'secondName': secondName,
      if (secondRa != null) 'secondRa': secondRa,
      if (secondDec != null) 'secondDec': secondDec,
      if (secondSeparation != null) 'secondSeparation': secondSeparation,
    };
  }

  factory SavedStar.fromJson(Map<String, dynamic> json) {
    return SavedStar(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      scientificName: json['scientificName'] as String?,
      registrationNumber: json['registrationNumber'] as String?,
      ra: (json['ra'] as num?)?.toDouble(),
      dec: (json['dec'] as num?)?.toDouble(),
      magnitude: (json['magnitude'] as num?)?.toDouble(),
      savedAt: json['savedAt'] != null
          ? DateTime.parse(json['savedAt'] as String)
          : DateTime.now(),
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
      removedFromRegistry: json['removedFromRegistry'] as bool? ?? false,
      removalReason: json['removalReason'] as String?,
      firstName: cleanSecondName(json['firstName']),
      secondName: cleanSecondName(json['secondName']),
      secondRa: (json['secondRa'] as num?)?.toDouble(),
      secondDec: (json['secondDec'] as num?)?.toDouble(),
      secondSeparation: (json['secondSeparation'] as num?)?.toDouble(),
    );
  }

  /// Create a copy with updated fields
  SavedStar copyWith({
    String? id,
    String? displayName,
    String? scientificName,
    String? registrationNumber,
    double? ra,
    double? dec,
    double? magnitude,
    DateTime? savedAt,
    bool? notificationsEnabled,
    bool? removedFromRegistry,
    String? removalReason,
  }) {
    final removed = removedFromRegistry ?? this.removedFromRegistry;
    return SavedStar(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      scientificName: scientificName ?? this.scientificName,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      ra: ra ?? this.ra,
      dec: dec ?? this.dec,
      magnitude: magnitude ?? this.magnitude,
      savedAt: savedAt ?? this.savedAt,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      removedFromRegistry: removed,
      // A reinstated star drops its stale removal reason
      removalReason: removed ? (removalReason ?? this.removalReason) : null,
      firstName: firstName,
      secondName: secondName,
      secondRa: secondRa,
      secondDec: secondDec,
      secondSeparation: secondSeparation,
    );
  }

  /// Whether the companion of a binary pair can be marked on its own in the
  /// sky: it needs a second name, a position and a known separation.
  /// The name of star A alone. Pairs saved before the first name was stored
  /// fall back to cutting it out of [displayName].
  String? get firstStarName => secondName == null
      ? null
      : firstName ?? firstPairName(displayName, secondName!);

  bool get hasSecondStarPosition =>
      secondName != null &&
      secondRa != null &&
      secondDec != null &&
      secondSeparation != null;

  /// Whether [other] carries the same second-star data
  bool hasSameSecondStar(SavedStar other) =>
      firstName == other.firstName &&
      secondName == other.secondName &&
      secondRa == other.secondRa &&
      secondDec == other.secondDec &&
      secondSeparation == other.secondSeparation;

  /// Copy with the second-star data replaced outright (unlike [copyWith],
  /// null clears it), for when the registry's data changes.
  SavedStar withSecondStar({
    String? firstName,
    String? secondName,
    double? secondRa,
    double? secondDec,
    double? secondSeparation,
  }) {
    return SavedStar(
      id: id,
      displayName: displayName,
      scientificName: scientificName,
      registrationNumber: registrationNumber,
      ra: ra,
      dec: dec,
      magnitude: magnitude,
      savedAt: savedAt,
      notificationsEnabled: notificationsEnabled,
      removedFromRegistry: removedFromRegistry,
      removalReason: removalReason,
      firstName: firstName,
      secondName: secondName,
      secondRa: secondRa,
      secondDec: secondDec,
      secondSeparation: secondSeparation,
    );
  }
}

/// Service for managing saved stars
class SavedStarsService extends ChangeNotifier {
  static const String _storageKey = 'saved_stars';
  static SavedStarsService? _instance;

  final List<SavedStar> _savedStars = [];
  bool _isLoaded = false;

  SavedStarsService._();

  /// Get the singleton instance
  static SavedStarsService get instance {
    _instance ??= SavedStarsService._();
    return _instance!;
  }

  /// Get all saved stars
  List<SavedStar> get savedStars => List.unmodifiable(_savedStars);

  /// Check if loaded
  bool get isLoaded => _isLoaded;

  /// Check if user has any saved star with a valid registration number.
  /// Users with valid registration get the app for free.
  bool hasValidRegistration() {
    return _savedStars.any((star) =>
      star.registrationNumber != null &&
      star.registrationNumber!.isNotEmpty &&
      !star.removedFromRegistry
    );
  }

  /// Load saved stars from storage
  Future<void> load() async {
    if (_isLoaded) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_storageKey);
      if (jsonString != null) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        _savedStars.clear();
        _savedStars.addAll(
          jsonList.map((json) => SavedStar.fromJson(json as Map<String, dynamic>)),
        );
      }
      _isLoaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading saved stars: $e');
      _isLoaded = true;
    }
  }

  /// Save to storage
  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _savedStars.map((star) => star.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(jsonList));
    } catch (e) {
      debugPrint('Error saving stars: $e');
    }
  }

  /// Check if a star is saved by its ID
  bool isSaved(String id) {
    return _savedStars.any((star) => star.id == id);
  }

  /// Find a saved star by its scientific name (e.g., "HIP14778" or "HIP 14778")
  SavedStar? findByScientificName(String scientificName) {
    // Normalize the name by removing spaces for comparison
    final normalized = scientificName.replaceAll(' ', '').toUpperCase();
    return _savedStars.cast<SavedStar?>().firstWhere(
      (star) {
        if (star?.scientificName == null) return false;
        final starNormalized = star!.scientificName!.replaceAll(' ', '').toUpperCase();
        return starNormalized == normalized;
      },
      orElse: () => null,
    );
  }

  /// Find a saved star by ID
  SavedStar? findById(String id) {
    return _savedStars.cast<SavedStar?>().firstWhere(
      (star) => star?.id == id,
      orElse: () => null,
    );
  }

  /// Find a saved star by its registry registration number
  SavedStar? findByRegistrationNumber(String registrationNumber) {
    final normalized = registrationNumber.trim().toUpperCase();
    if (normalized.isEmpty) return null;
    return _savedStars.cast<SavedStar?>().firstWhere(
      (star) => star?.registrationNumber?.trim().toUpperCase() == normalized,
      orElse: () => null,
    );
  }

  /// Save a star
  ///
  /// If the star is already saved and [star] comes from a registry lookup
  /// (has a registration number), the saved entry is refreshed with the
  /// current registered name instead of being skipped, so renames in the
  /// registry reach the list, the sky labels and Firestore.
  Future<void> saveStar(SavedStar star) async {
    SavedStar? existing = findById(star.id);
    if (existing == null &&
        star.scientificName != null &&
        star.scientificName!.isNotEmpty) {
      existing = findByScientificName(star.scientificName!);
    }

    if (existing != null) {
      final regNumber = star.registrationNumber;
      if (regNumber == null || regNumber.isEmpty) return;
      if (existing.displayName == star.displayName &&
          existing.registrationNumber == regNumber &&
          !existing.removedFromRegistry &&
          existing.hasSameSecondStar(star)) {
        return;
      }
      await updateStar(existing
          .copyWith(
            displayName: star.displayName,
            registrationNumber: regNumber,
            removedFromRegistry: false,
          )
          .withSecondStar(
            firstName: star.firstName,
            secondName: star.secondName,
            secondRa: star.secondRa,
            secondDec: star.secondDec,
            secondSeparation: star.secondSeparation,
          ));
      return;
    }

    _savedStars.insert(0, star); // Add to beginning
    notifyListeners();
    await _save();
  }

  /// Remove a star by ID
  Future<void> removeStar(String id) async {
    _savedStars.removeWhere((star) => star.id == id);
    notifyListeners();
    await _save();
  }

  /// Toggle save state for a star
  Future<bool> toggleStar(SavedStar star) async {
    // Check if already saved by ID or scientific name
    final existingById = findById(star.id);
    final existingByName = star.scientificName != null && star.scientificName!.isNotEmpty
        ? findByScientificName(star.scientificName!)
        : null;
    final existing = existingById ?? existingByName;

    if (existing != null) {
      await removeStar(existing.id);
      return false;
    } else {
      await saveStar(star);
      return true;
    }
  }

  /// Clear all saved stars
  Future<void> clearAll() async {
    _savedStars.clear();
    notifyListeners();
    await _save();
  }

  /// Toggle notifications for a specific star
  Future<void> toggleStarNotifications(String starId, bool enabled) async {
    final index = _savedStars.indexWhere((s) => s.id == starId);
    if (index == -1) return;

    _savedStars[index] = _savedStars[index].copyWith(
      notificationsEnabled: enabled,
    );
    notifyListeners();
    await _save();
  }

  /// Flag a saved star as removed from the registry.
  /// Returns true only when the star was not already flagged, so callers
  /// can warn the user once per removal.
  Future<bool> markRemovedFromRegistry(String id, {String? reason}) async {
    final existing = findById(id);
    if (existing == null || existing.removedFromRegistry) return false;
    await updateStar(existing.copyWith(
      removedFromRegistry: true,
      removalReason: reason,
    ));
    return true;
  }

  /// Update a star's data
  Future<void> updateStar(SavedStar star) async {
    final index = _savedStars.indexWhere((s) => s.id == star.id);
    if (index == -1) return;

    _savedStars[index] = star;
    notifyListeners();
    await _save();
  }
}
