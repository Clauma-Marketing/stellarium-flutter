import 'package:flutter_test/flutter_test.dart';
import 'package:Night_Sky_Guide/services/saved_stars_service.dart';
import 'package:Night_Sky_Guide/utils/binary_pair.dart';
import 'package:Night_Sky_Guide/widgets/binary_pair_diagram.dart';
import 'package:Night_Sky_Guide/widgets/star_info_sheet.dart';

/// A registry lookup answer for a normal registration, as production sends
/// it today.
Map<String, dynamic> singleResponse() => {
      'found': true,
      'match': 'HIP3821',
      'short_name': 'Eta Cassiopeiae',
      'model': 'star',
      'types': ['**'],
      'names': ['HIP 3821', 'HD 4614'],
      'model_data': {
        'ra': 12.2762,
        'de': 57.8152,
        'j2000ra': '00 49 06.29',
        'j2000dec': '+57 48 54.7',
        'Vmag': 3.44,
      },
      'info': {
        'resolved': true,
        'name': 'Anna',
        'registration_date': '2026-12-01',
        'registration_number': '1234-3821-5678901',
        'register': 'star-registration.com',
        'hip': 3821,
      },
    };

/// The same answer for a binary registration with two names.
Map<String, dynamic> pairResponse() {
  final json = singleResponse();
  final info = json['info'] as Map<String, dynamic>;
  info['name'] = 'Anna & Ben';
  info['star_names'] = ['Anna', 'Ben'];
  json['second_star'] = {
    'name': 'Ben',
    'ra': 12.2731,
    'de': 57.8183,
    'j2000ra': '00 49 05.54',
    'j2000dec': '+57 49 05.9',
    'vmag': 7.51,
    'separation': 13.5,
    'position_angle': 326,
    'component': 'B',
    'wds_id': '00491+5749',
  };
  return json;
}

void main() {
  group('parseStarNames', () {
    test('reads two names, first star first', () {
      expect(parseStarNames(['Anna', 'Ben']), ['Anna', 'Ben']);
      expect(parseStarNames([' Anna ', 'Ben ']), ['Anna', 'Ben']);
    });

    test('is null for anything but two non-blank names', () {
      expect(parseStarNames(null), isNull);
      expect(parseStarNames('Anna & Ben'), isNull);
      expect(parseStarNames([]), isNull);
      expect(parseStarNames(['Anna']), isNull);
      expect(parseStarNames(['Anna', 'Ben', 'Cleo']), isNull);
      expect(parseStarNames(['Anna', '  ']), isNull);
      expect(parseStarNames(['Anna', 7]), isNull);
    });
  });

  group('firstPairName', () {
    test('strips the second name from the combined name', () {
      expect(firstPairName('Anna & Ben', 'Ben'), 'Anna');
      expect(firstPairName('Tom & Jerry & Ben', 'Ben'), 'Tom & Jerry');
    });

    test('returns the name unchanged when it is not a joined pair', () {
      expect(firstPairName('Anna', 'Ben'), 'Anna');
      expect(firstPairName('Ben', 'Ben'), 'Ben');
    });
  });

  group('formatSeparation', () {
    test('keeps one decimal and drops a trailing zero', () {
      expect(formatSeparation(13.5), '13.5″');
      expect(formatSeparation(13.04), '13″');
      expect(formatSeparation(2.27), '2.3″');
      expect(formatSeparation(120), '120″');
    });
  });

  group('SecondStar.tryParse', () {
    test('reads every field', () {
      final star = SecondStar.tryParse(pairResponse()['second_star'])!;
      expect(star.name, 'Ben');
      expect(star.rightAscension, 12.2731);
      expect(star.declination, 57.8183);
      expect(star.j2000Ra, '00 49 05.54');
      expect(star.j2000Dec, '+57 49 05.9');
      expect(star.vMagnitude, 7.51);
      expect(star.separation, 13.5);
      expect(star.positionAngle, 326);
      expect(star.component, 'B');
      expect(star.wdsId, '00491+5749');
    });

    test('accepts a missing brightness and numbers sent as strings', () {
      final star = SecondStar.tryParse({
        'name': 'Ben',
        'ra': '12.2731',
        'de': '57.8183',
        'vmag': null,
        'separation': '13.5',
      })!;
      expect(star.vMagnitude, isNull);
      expect(star.rightAscension, 12.2731);
      expect(star.separation, 13.5);
    });

    test('is null without a name or a position', () {
      expect(SecondStar.tryParse(null), isNull);
      expect(SecondStar.tryParse('Ben'), isNull);
      expect(SecondStar.tryParse({'name': 'Ben'}), isNull);
      expect(SecondStar.tryParse({'name': '', 'ra': 1, 'de': 2}), isNull);
      expect(SecondStar.tryParse({'ra': 1, 'de': 2}), isNull);
    });

    test('ignores a separation of zero', () {
      final star = SecondStar.tryParse(
          {'name': 'Ben', 'ra': 1, 'de': 2, 'separation': 0})!;
      expect(star.separation, isNull);
    });
  });

  group('StarInfo.fromApiResponse', () {
    test('a normal registration is unchanged', () {
      final info = StarInfo.fromApiResponse(singleResponse());
      expect(info.found, isTrue);
      expect(info.isRegistered, isTrue);
      expect(info.registryInfo!.name, 'Anna');
      expect(info.registryInfo!.nameA, isNull);
      expect(info.registryInfo!.nameB, isNull);
      expect(info.registryInfo!.hasSecondName, isFalse);
      expect(info.registryInfo!.displayName, 'Anna');
      expect(info.secondStar, isNull);
      expect(info.hipIdentifier, 'HIP 3821');
    });

    test('a pair shows the delivered name and carries the single names', () {
      final info = StarInfo.fromApiResponse(pairResponse());
      expect(info.registryInfo!.name, 'Anna & Ben');
      expect(info.registryInfo!.displayName, 'Anna & Ben');
      expect(info.registryInfo!.hasSecondName, isTrue);
      expect(info.registryInfo!.nameA, 'Anna');
      expect(info.registryInfo!.nameB, 'Ben');
      expect(info.secondStar!.name, 'Ben');
      expect(info.secondStar!.separation, 13.5);
      // Star A's own data is untouched
      expect(info.modelData!.vMagnitude, 3.44);
      expect(info.hipIdentifier, 'HIP 3821');
    });

    test('a pair without a known companion keeps its names', () {
      final json = pairResponse()..remove('second_star');
      final info = StarInfo.fromApiResponse(json);
      expect(info.registryInfo!.displayName, 'Anna & Ben');
      expect(info.registryInfo!.hasSecondName, isTrue);
      expect(info.secondStar, isNull);
    });

    test('without star_names it is one star, whatever else is sent', () {
      final json = pairResponse();
      (json['info'] as Map<String, dynamic>).remove('star_names');
      final info = StarInfo.fromApiResponse(json);
      expect(info.registryInfo!.displayName, 'Anna & Ben');
      expect(info.registryInfo!.hasSecondName, isFalse);
      expect(info.registryInfo!.nameB, isNull);
      expect(info.secondStar, isNull);
    });

    test('name_b is ignored and never joined onto the name', () {
      final json = pairResponse();
      (json['info'] as Map<String, dynamic>)['name_b'] = 'Ben';
      expect(StarInfo.fromApiResponse(json).registryInfo!.displayName,
          'Anna & Ben');

      final old = singleResponse();
      (old['info'] as Map<String, dynamic>)['name_b'] = 'Ben';
      final info = StarInfo.fromApiResponse(old);
      expect(info.registryInfo!.displayName, 'Anna');
      expect(info.registryInfo!.hasSecondName, isFalse);
    });

    test('a single name in star_names counts as none', () {
      final json = pairResponse();
      (json['info'] as Map<String, dynamic>)['star_names'] = ['Anna'];
      final info = StarInfo.fromApiResponse(json);
      expect(info.registryInfo!.hasSecondName, isFalse);
      expect(info.secondStar, isNull);
    });
  });

  group('SavedStar', () {
    test('entries saved before two names existed load unchanged', () {
      final star = SavedStar.fromJson({
        'id': 'HIP3821',
        'displayName': 'Anna',
        'scientificName': 'HIP3821',
        'registrationNumber': '1234-3821-5678901',
        'ra': 12.2762,
        'dec': 57.8152,
        'magnitude': 3.44,
        'savedAt': '2026-10-01T12:00:00.000',
        'notificationsEnabled': true,
        'removedFromRegistry': false,
        'removalReason': null,
      });
      expect(star.displayName, 'Anna');
      expect(star.secondName, isNull);
      expect(star.hasSecondStarPosition, isFalse);
      // And they are written back without any new keys
      expect(star.toJson().containsKey('firstName'), isFalse);
      expect(star.toJson().containsKey('secondName'), isFalse);
      expect(star.toJson().containsKey('secondRa'), isFalse);
    });

    test('the second star survives a save and load', () {
      final star = SavedStar(
        id: 'HIP3821',
        displayName: 'Anna & Ben',
        secondName: 'Ben',
        secondRa: 12.2731,
        secondDec: 57.8183,
        secondSeparation: 13.5,
      );
      final loaded = SavedStar.fromJson(star.toJson());
      expect(loaded.displayName, 'Anna & Ben');
      expect(loaded.secondName, 'Ben');
      expect(loaded.secondRa, 12.2731);
      expect(loaded.secondDec, 57.8183);
      expect(loaded.secondSeparation, 13.5);
      expect(loaded.hasSecondStarPosition, isTrue);
      expect(loaded.hasSameSecondStar(star), isTrue);
    });

    test('copyWith keeps the second star, withSecondStar replaces it', () {
      final star = SavedStar(
        id: 'HIP3821',
        displayName: 'Anna & Ben',
        secondName: 'Ben',
        secondRa: 12.2731,
        secondDec: 57.8183,
        secondSeparation: 13.5,
      );
      expect(star.copyWith(notificationsEnabled: false).secondName, 'Ben');

      final cleared = star.withSecondStar();
      expect(cleared.secondName, isNull);
      expect(cleared.hasSecondStarPosition, isFalse);
      expect(cleared.id, star.id);
      expect(cleared.savedAt, star.savedAt);
    });

    test('a pair saved by 3.6.7 keeps its name and finds the first name', () {
      // 3.6.7 stored the joined name and the second name, no first name
      final star = SavedStar.fromJson({
        'id': 'HIP3821',
        'displayName': 'Anna & Ben',
        'savedAt': '2026-12-06T12:00:00.000',
        'secondName': 'Ben',
        'secondRa': 12.2731,
        'secondDec': 57.8183,
        'secondSeparation': 13.5,
      });
      expect(star.displayName, 'Anna & Ben');
      expect(star.firstName, isNull);
      expect(star.firstStarName, 'Anna');

      // The next registry sync writes the delivered name and both single names
      final synced = star.copyWith(displayName: 'Anna & Ben').withSecondStar(
          firstName: 'Anna',
          secondName: 'Ben',
          secondRa: 12.2731,
          secondDec: 57.8183,
          secondSeparation: 13.5);
      expect(synced.displayName, 'Anna & Ben');
      expect(synced.firstStarName, 'Anna');
      expect(SavedStar.fromJson(synced.toJson()).firstName, 'Anna');
    });

    test('the first name does not depend on how the names are joined', () {
      final star = SavedStar(
          id: 'HIP3821',
          displayName: 'Anna und Ben',
          firstName: 'Anna',
          secondName: 'Ben');
      expect(star.firstStarName, 'Anna');
      expect(SavedStar(id: 'HIP1', displayName: 'Anna').firstStarName, isNull);
    });

    test('a second name without a position cannot be marked on its own', () {
      final star = SavedStar(
          id: 'HIP3821', displayName: 'Anna & Ben', secondName: 'Ben');
      expect(star.hasSecondStarPosition, isFalse);
    });
  });

  group('BinaryPairDiagram', () {
    test('draws north up and east to the left', () {
      final north = BinaryPairDiagram.pairDirection(0);
      expect(north.dx, closeTo(0, 1e-9));
      expect(north.dy, closeTo(-1, 1e-9));
      final east = BinaryPairDiagram.pairDirection(90);
      expect(east.dx, closeTo(-1, 1e-9));
      expect(east.dy, closeTo(0, 1e-9));
    });

    test('puts the stars side by side without a position angle', () {
      expect(BinaryPairDiagram.pairDirection(null).dx, 1);
      expect(BinaryPairDiagram.pairDirection(double.nan).dx, 1);
    });

    test('draws the brighter star bigger', () {
      final bright = BinaryPairDiagram.starRadius(3.4, fallback: 5);
      final faint = BinaryPairDiagram.starRadius(7.5, fallback: 5);
      expect(bright, greaterThan(faint));
      expect(BinaryPairDiagram.starRadius(null, fallback: 5), 5);
    });
  });
}
