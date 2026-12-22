import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/features/location/data/city_repository.dart';
import 'package:salat/shared/models/city.dart';
import 'package:salat/shared/models/saved_location.dart';

const Map<String, String> _countries = {
  'KE': 'Kenya',
  'GB': 'United Kingdom',
  'SA': 'Saudi Arabia',
  'EG': 'Egypt',
  'BR': 'Brazil',
  'US': 'United States',
  'JP': 'Japan',
  'DE': 'Germany',
};

const List<List<Object?>> _cities = [
  ['Nairobi', 'Nairobi', 'KE', 'Nairobi County', -1.2921, 36.8219, 'Africa/Nairobi', 4397073, <String>[]],
  ['Mombasa', 'Mombasa', 'KE', 'Mombasa County', -4.0435, 39.6682, 'Africa/Nairobi', 1208333, <String>[]],
  ['Kisumu', 'Kisumu', 'KE', 'Kisumu County', -0.0917, 34.7680, 'Africa/Nairobi', 1155574, <String>[]],
  ['Nakuru', 'Nakuru', 'KE', 'Nakuru County', -0.3031, 36.0800, 'Africa/Nairobi', 570674, <String>[]],
  ['London', 'London', 'GB', 'England', 51.5074, -0.1278, 'Europe/London', 8961989, <String>[]],
  ["Ta'if", "Ta'if", 'SA', 'Makkah Province', 21.2703, 40.4158, 'Asia/Riyadh', 530848, ['Taif', 'الطائف']],
  ['Makkah', 'Makkah', 'SA', 'Makkah Province', 21.4225, 39.8262, 'Asia/Riyadh', 1323624, ['Mecca', 'Makkah Al Mukarramah']],
  ['Al-Qahirah', 'Al-Qahirah', 'EG', 'Cairo Governorate', 30.0626, 31.2497, 'Africa/Cairo', 9606916, ['Cairo']],
  ['São Paulo', 'Sao Paulo', 'BR', 'São Paulo', -23.5475, -46.6361, 'America/Sao_Paulo', 10021295, <String>[]],
  ['New York City', 'New York City', 'US', 'New York', 40.7143, -74.0060, 'America/New_York', 8804190, ['New York', 'NYC']],
  ['Tokyo', 'Tokyo', 'JP', 'Tokyo', 35.6895, 139.6917, 'Asia/Tokyo', 13960000, ['Tokio']],
  ['München', 'Munchen', 'DE', 'Bavaria', 48.1374, 11.5755, 'Europe/Berlin', 1471508, ['Munich', 'Muenchen']],
];

Uint8List _fixtureBytes({
  List<List<Object?>> cities = _cities,
  Map<String, String> countries = _countries,
}) {
  final payload = jsonEncode({'countries': countries, 'cities': cities});
  return Uint8List.fromList(gzip.encode(utf8.encode(payload)));
}

ByteData _byteData(Uint8List bytes) => ByteData.sublistView(bytes);

CityRepository _repository({
  List<List<Object?>> cities = _cities,
  Future<ByteData> Function(String key)? overrideLoader,
  List<String>? loadedKeys,
}) {
  final bytes = _fixtureBytes(cities: cities);
  return CityRepository(
    assetLoader: (key) async {
      loadedKeys?.add(key);
      if (overrideLoader != null) return overrideLoader(key);
      return _byteData(bytes);
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('foldForSearch', () {
    test('lowercases, strips diacritics and collapses whitespace', () {
      expect(foldForSearch('  São   Paulo '), 'sao paulo');
      expect(foldForSearch('München'), 'munchen');
      expect(foldForSearch('Zürich'), 'zurich');
      expect(foldForSearch('  '), '');
      expect(foldForSearch('Nairobi, Kenya!'), 'nairobi kenya');
      // Apostrophes (straight or curly) and hyphens are normalized away so
      // "Ta'if" and "Taif" match the same way.
      expect(foldForSearch("Ta'if"), 'taif');
      expect(foldForSearch('Ta’if'), 'taif');
      expect(foldForSearch('Al-Qahirah'), 'al qahirah');
    });

    test('handles non-Latin scripts gracefully', () {
      expect(foldForSearch('الطائف'), '');
      expect(foldForSearch('Nairobi الطائف'), 'nairobi');
      expect(foldForSearch('Straße'), 'strasse');
    });
  });

  group('City model', () {
    const city = City(
      name: 'Nairobi',
      asciiName: 'Nairobi',
      countryCode: 'KE',
      countryName: 'Kenya',
      region: 'Nairobi County',
      latitude: -1.2921,
      longitude: 36.8219,
      timeZoneId: 'Africa/Nairobi',
      population: 4397073,
      alternateNames: [],
    );

    test('id, names and subtitle', () {
      expect(city.id, 'city:nairobi|KE|-1.292|36.822');
      expect(city.fullName, 'Nairobi, Kenya');
      expect(city.subtitle, 'Nairobi County, Kenya');
      const noRegion = City(
        name: 'Nairobi',
        asciiName: 'Nairobi',
        countryCode: 'KE',
        countryName: 'Kenya',
        region: '',
        latitude: -1.2921,
        longitude: 36.8219,
        timeZoneId: 'Africa/Nairobi',
        population: 0,
        alternateNames: [],
      );
      expect(noRegion.subtitle, 'Kenya');
      // Region identical to the city name is omitted from the subtitle.
      const sameRegion = City(
        name: 'Singapore',
        asciiName: 'Singapore',
        countryCode: 'SG',
        countryName: 'Singapore',
        region: 'Singapore',
        latitude: 1.29,
        longitude: 103.85,
        timeZoneId: 'Asia/Singapore',
        population: 0,
        alternateNames: [],
      );
      expect(sameRegion.subtitle, 'Singapore');
    });

    test('toSavedLocation maps every field', () {
      final now = DateTime.utc(2026, 12, 22);
      final saved = city.toSavedLocation(now: now);
      expect(saved.id, city.id);
      expect(saved.displayName, 'Nairobi');
      expect(saved.region, 'Nairobi County');
      expect(saved.country, 'Kenya');
      expect(saved.countryCode, 'KE');
      expect(saved.latitude, city.latitude);
      expect(saved.longitude, city.longitude);
      expect(saved.timeZoneId, 'Africa/Nairobi');
      expect(saved.source, LocationSource.manual);
      expect(saved.updatedAt, now);
      expect(city.toString(), contains('Nairobi'));
    });
  });

  group('CityRepository loading', () {
    test('decodes the bundled format and skips malformed entries', () async {
      final keys = <String>[];
      final repo = _repository(
        cities: [
          ..._cities,
          ['Short', 'Entry'],
          <Object?>['No Population', 'NoPop', 'KE', '', 0, 0, 'UTC'],
        ],
        loadedKeys: keys,
      );
      expect(repo.isLoaded, isFalse);
      expect(repo.cities, isEmpty);
      expect(repo.search('nairobi'), isEmpty);

      await repo.ensureLoaded();
      expect(repo.isLoaded, isTrue);
      expect(keys, [CityRepository.defaultAssetPath]);
      expect(repo.cities, hasLength(_cities.length));

      // Safe to call again; the asset is only read once.
      await repo.ensureLoaded();
      await Future.wait([repo.ensureLoaded(), repo.ensureLoaded()]);
      expect(keys, hasLength(1));

      final nairobi = repo.cities.first;
      expect(nairobi.name, 'Nairobi');
      expect(nairobi.countryName, 'Kenya');
      expect(nairobi.region, 'Nairobi County');
      expect(nairobi.timeZoneId, 'Africa/Nairobi');
      expect(nairobi.population, 4397073);
      expect(nairobi.alternateNames, isEmpty);
      final taif = repo.cities.firstWhere((c) => c.asciiName == "Ta'if");
      expect(taif.alternateNames, ['Taif', 'الطائف']);
    });

    test('concurrent callers share one load', () async {
      var loads = 0;
      final repo = _repository(
        overrideLoader: (key) async {
          loads++;
          await Future<void>.delayed(const Duration(milliseconds: 5));
          return _byteData(_fixtureBytes());
        },
      );
      await Future.wait([repo.ensureLoaded(), repo.ensureLoaded(), repo.ensureLoaded()]);
      expect(loads, 1);
      expect(repo.cities, isNotEmpty);
    });

    test('falls back to country code when the country name is missing', () async {
      final repo = _repository(
        cities: [
          ['Nowhere', 'Nowhere', 'ZZ', '', 0, 0, 'UTC', 10, <String>[]],
        ],
      );
      await repo.ensureLoaded();
      expect(repo.cities.single.countryName, 'ZZ');
    });

    test('a load failure propagates and can be retried', () async {
      var attempts = 0;
      final repo = _repository(
        overrideLoader: (key) async {
          attempts++;
          if (attempts == 1) throw StateError('asset missing');
          return _byteData(_fixtureBytes());
        },
      );
      await expectLater(repo.ensureLoaded(), throwsStateError);
      expect(repo.isLoaded, isFalse);
      await repo.ensureLoaded();
      expect(repo.isLoaded, isTrue);
      expect(attempts, 2);
      expect(repo.search('nairobi'), isNotEmpty);
    });

    test('non-object payloads are rejected', () async {
      final raw = Uint8List.fromList(gzip.encode(utf8.encode('[1,2,3]')));
      final repo = CityRepository(assetLoader: (key) async => _byteData(raw));
      await expectLater(repo.ensureLoaded(), throwsFormatException);
      expect(repo.isLoaded, isFalse);
    });
  });

  group('CityRepository.search', () {
    late CityRepository repo;

    setUp(() async {
      repo = _repository();
      await repo.ensureLoaded();
    });

    test('exact and prefix matches rank the biggest city first', () {
      final results = repo.search('nairobi');
      expect(results.first.asciiName, 'Nairobi');
      expect(repo.search('NAIROBI').first.asciiName, 'Nairobi');
      expect(repo.search('nair').first.asciiName, 'Nairobi');
      expect(repo.search('nairo').first.asciiName, 'Nairobi');
    });

    test('matches alternate names (Taif, Mecca, Cairo, Munich)', () {
      expect(repo.search('taif').first.asciiName, "Ta'if");
      expect(repo.search("ta'if").first.asciiName, "Ta'if");
      expect(repo.search('mecca').first.asciiName, 'Makkah');
      expect(repo.search('cairo').first.asciiName, 'Al-Qahirah');
      expect(repo.search('munich').first.asciiName, 'Munchen');
      expect(repo.search('tokio').first.asciiName, 'Tokyo');
      expect(repo.search('nyc').first.asciiName, 'New York City');
    });

    test('ignores diacritics in both the data and the query', () {
      expect(repo.search('sao paulo').first.asciiName, 'Sao Paulo');
      expect(repo.search('São Paulo').first.asciiName, 'Sao Paulo');
      expect(repo.search('munchen').first.asciiName, 'Munchen');
      expect(repo.search('münchen').first.asciiName, 'Munchen');
    });

    test('multi-token queries can include the country name', () {
      final results = repo.search('mombasa kenya');
      expect(results.first.asciiName, 'Mombasa');
      final kenyaCities = repo.search('kenya');
      expect(kenyaCities.map((c) => c.asciiName), containsAll(['Nairobi', 'Mombasa', 'Kisumu', 'Nakuru']));
      expect(kenyaCities.map((c) => c.countryCode).toSet(), {'KE'});
    });

    test('matches regions', () {
      final results = repo.search('makkah province');
      expect(results.map((c) => c.asciiName), containsAll(["Ta'if", 'Makkah']));
    });

    test('blank and unmatched queries return an empty list', () {
      expect(repo.search(''), isEmpty);
      expect(repo.search('   '), isEmpty);
      expect(repo.search('!!!'), isEmpty);
      expect(repo.search('atlantis'), isEmpty);
    });

    test('limit is respected', () {
      expect(repo.search('a', limit: 2), hasLength(2));
      expect(repo.search('a', limit: 0), isEmpty);
      expect(repo.search('a', limit: 100).length, lessThanOrEqualTo(repo.cities.length));
    });

    test('larger population wins when scores tie', () async {
      final repo = _repository(
        cities: [
          ['Springfield', 'Springfield', 'US', 'Illinois', 39.8, -89.6, 'America/Chicago', 114394, <String>[]],
          ['Springfield', 'Springfield', 'US', 'Missouri', 37.2, -93.3, 'America/Chicago', 169176, <String>[]],
          ['Springfield', 'Springfield', 'US', 'Massachusetts', 42.1, -72.6, 'America/New_York', 155929, <String>[]],
        ],
      );
      await repo.ensureLoaded();
      final results = repo.search('springfield');
      expect(results.map((c) => c.region), ['Missouri', 'Massachusetts', 'Illinois']);
    });
  });

  group('CityRepository.featuredCities', () {
    test('lists Kenyan towns first, then the most populous cities', () async {
      final repo = _repository();
      await repo.ensureLoaded();
      final featured = repo.featuredCities(limit: 10);
      expect(featured.take(4).map((c) => c.asciiName), ['Nairobi', 'Mombasa', 'Kisumu', 'Nakuru']);
      final rest = featured.skip(4).toList();
      // Remaining are the most populous non-Kenyan cities in descending order.
      for (var i = 1; i < rest.length; i++) {
        expect(rest[i].population, lessThanOrEqualTo(rest[i - 1].population));
      }
      expect(rest.first.asciiName, 'Tokyo');
      expect(featured.map((c) => c.id).toSet(), hasLength(featured.length));
    });

    test('respects the limit and is empty before loading', () async {
      final repo = _repository();
      expect(repo.featuredCities(), isEmpty);
      await repo.ensureLoaded();
      expect(repo.featuredCities(limit: 2).map((c) => c.asciiName), ['Nairobi', 'Mombasa']);
      expect(repo.featuredCities(limit: 100).length, _cities.length);
    });
  });

  group('CityRepository.nearest', () {
    late CityRepository repo;

    setUp(() async {
      repo = _repository();
      await repo.ensureLoaded();
    });

    test('finds the closest bundled city to a coordinate', () {
      // Just outside Nairobi.
      expect(repo.nearest(-1.30, 36.83)?.asciiName, 'Nairobi');
      // Mombasa.
      expect(repo.nearest(-4.05, 39.67)?.asciiName, 'Mombasa');
      // London.
      expect(repo.nearest(51.5, -0.1)?.asciiName, 'London');
      // Near Mecca.
      expect(repo.nearest(21.4, 39.8)?.asciiName, 'Makkah');
    });

    test('returns null before loading or when nothing is close enough', () async {
      final unloaded = _repository();
      expect(unloaded.nearest(-1.29, 36.82), isNull);

      // Middle of the Pacific Ocean: far from every fixture city.
      expect(repo.nearest(0, -140), isNull);
      // ~1.1 km north of the Nairobi fixture: included by default, excluded
      // by a tighter 0.5 km radius.
      expect(repo.nearest(-1.2821, 36.8219, maxDistanceKm: 0.5), isNull);
      expect(repo.nearest(-2.5, 38.5, maxDistanceKm: 100), isNull);
      // Wider radius accepts.
      expect(repo.nearest(-1.2921, 36.8219, maxDistanceKm: 1)?.asciiName, 'Nairobi');
    });
  });

  group('CityRepository.distanceKm', () {
    test('one degree of latitude is about 111.2 km', () {
      expect(CityRepository.distanceKm(0, 0, 0, 1), closeTo(111.195, 0.01));
      expect(CityRepository.distanceKm(0, 0, 1, 0), closeTo(111.195, 0.01));
    });

    test('reference distances and symmetry', () {
      expect(CityRepository.distanceKm(-1.2921, 36.8219, -4.0435, 39.6682), closeTo(439.92, 0.5));
      expect(CityRepository.distanceKm(-1.2921, 36.8219, 51.5074, -0.1278), closeTo(6820.54, 2));
      expect(
        CityRepository.distanceKm(-1.2921, 36.8219, 51.5074, -0.1278),
        CityRepository.distanceKm(51.5074, -0.1278, -1.2921, 36.8219),
      );
      expect(CityRepository.distanceKm(10, 10, 10, 10), 0);
    });
  });
}
