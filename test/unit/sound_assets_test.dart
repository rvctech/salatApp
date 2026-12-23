import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/constants/app_constants.dart';
import 'package:salat/features/settings/domain/app_settings.dart';

void main() {
  group('Bundled sound assets', () {
    test('ping, chime, short adhan and full adhan exist in assets/sounds', () {
      for (final name in [
        'ping.wav',
        'chime.wav',
        'adhan_short.mp3',
        'adhan_full.mp3',
      ]) {
        final file = File('assets/sounds/$name');
        expect(file.existsSync(), isTrue, reason: name);
        expect(file.lengthSync(), greaterThan(1000), reason: name);
      }

      // WAV files are valid RIFF/WAVE PCM containers.
      for (final name in ['ping.wav', 'chime.wav']) {
        final bytes = File('assets/sounds/$name').readAsBytesSync();
        expect(ascii.decode(bytes.sublist(0, 4)), 'RIFF', reason: name);
        expect(ascii.decode(bytes.sublist(8, 12)), 'WAVE', reason: name);
        expect(ascii.decode(bytes.sublist(12, 16)), 'fmt ', reason: name);
        final data = ByteData.sublistView(bytes);
        // 16-bit PCM, mono, 44.1 kHz.
        expect(data.getUint16(20, Endian.little), 1, reason: name); // PCM
        expect(data.getUint16(22, Endian.little), 1, reason: name); // mono
        expect(data.getUint32(24, Endian.little), 44100, reason: name);
        expect(data.getUint16(34, Endian.little), 16, reason: name);
      }
    });

    test('the short adhan is only the opening takbir, far shorter than the full adhan', () {
      final short = File('assets/sounds/adhan_short.mp3').readAsBytesSync();
      final full = File('assets/sounds/adhan_full.mp3').readAsBytesSync();
      // Both are MP3 files: either an ID3 tag or an MPEG frame sync word.
      bool isMp3(List<int> bytes) =>
          (bytes[0] == 0x49 && bytes[1] == 0x44 && bytes[2] == 0x33) ||
          (bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0);
      expect(isMp3(short), isTrue);
      expect(isMp3(full), isTrue);
      // ~11 s clip vs the ~86 s full recording.
      expect(short.length, inInclusiveRange(60000, 300000));
      expect(full.length, greaterThan(1000000));
      expect(short.length * 5, lessThan(full.length));
    });

    test('Android raw resources match the bundled sounds used by notifications', () {
      for (final name in ['ping.wav', 'adhan_short.mp3', 'adhan_full.mp3']) {
        final raw = File('android/app/src/main/res/raw/$name');
        final asset = File('assets/sounds/$name');
        expect(raw.existsSync(), isTrue, reason: name);
        expect(raw.readAsBytesSync(), asset.readAsBytesSync(), reason: name);
      }
      expect(File('android/app/src/main/res/raw/ping.wav').existsSync(), isTrue);
    });

    test('iOS bundle has CAF/WAV notification sounds referenced by the Xcode project', () {
      for (final name in ['ping.wav', 'adhan_short.caf', 'adhan_full.caf']) {
        final file = File('ios/Runner/$name');
        expect(file.existsSync(), isTrue, reason: name);
        expect(file.lengthSync(), greaterThan(10000), reason: name);
      }
      // CAF files are IMA4 in a CAF container ("caff" magic).
      for (final name in ['adhan_short.caf', 'adhan_full.caf']) {
        final bytes = File('ios/Runner/$name').readAsBytesSync();
        expect(ascii.decode(bytes.sublist(0, 4)), 'caff', reason: name);
      }
      final pbxproj = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
      for (final name in ['ping.wav', 'adhan_short.caf', 'adhan_full.caf']) {
        expect(pbxproj, contains('/* $name in Resources */'), reason: name);
        expect(pbxproj, contains('path = $name;'), reason: name);
      }
    });

    test('every adhan voice ships short+full clips on all platforms', () {
      final pbxproj = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
      for (final voice in AdhanVoice.values) {
        final shortName = voice.shortAsset.split('/').last;
        final fullName = voice.fullAsset.split('/').last;
        for (final name in [shortName, fullName]) {
          final asset = File('assets/sounds/$name');
          expect(asset.existsSync(), isTrue, reason: name);
          expect(asset.lengthSync(), greaterThan(50000), reason: name);
        }
        // Android raw copies match the bundled assets byte for byte.
        for (final pair in [
          (voice.rawShort, shortName),
          (voice.rawFull, fullName),
        ]) {
          final raw = File('android/app/src/main/res/raw/${pair.$1}.mp3');
          expect(raw.existsSync(), isTrue, reason: pair.$1);
          expect(
            raw.readAsBytesSync(),
            File('assets/sounds/${pair.$2}').readAsBytesSync(),
            reason: pair.$1,
          );
        }
        // iOS CAF files exist, are CAF containers and are in the project.
        for (final caf in [voice.iosShort, voice.iosFull]) {
          final file = File('ios/Runner/$caf');
          expect(file.existsSync(), isTrue, reason: caf);
          expect(ascii.decode(file.readAsBytesSync().sublist(0, 4)), 'caff', reason: caf);
          expect(pbxproj, contains('/* $caf in Resources */'), reason: caf);
          expect(pbxproj, contains('path = $caf;'), reason: caf);
        }
        // Each voice/length gets a distinct Android channel (immutable).
        expect(voice.channelId(full: false), isNot(voice.channelId(full: true)));
      }
      final channels = {
        for (final voice in AdhanVoice.values) ...[
          voice.channelId(full: false),
          voice.channelId(full: true),
        ],
      };
      expect(channels, hasLength(AdhanVoice.values.length * 2));
      // Android release keep rules name every runtime raw sound.
      final keep = File('android/app/src/main/res/raw/keep.xml').readAsStringSync();
      for (final voice in AdhanVoice.values) {
        expect(keep, contains('@raw/${voice.rawShort}'));
        expect(keep, contains('@raw/${voice.rawFull}'));
      }
    });

    test('generator script is kept alongside the other dev tools', () {
      final script = File('tool/build_sounds.py');
      expect(script.existsSync(), isTrue);
      final source = script.readAsStringSync();
      expect(source, contains('SHORT_ADHAN_END'));
      expect(source, contains('adhan_short.caf'));
      expect(source, contains('880.0, 1174.66'));
    });
  });

  group('AlertSound setting', () {
    test('offers ping, short adhan and full adhan with clear labels', () {
      expect(AlertSound.values, [
        AlertSound.ping,
        AlertSound.adhanShort,
        AlertSound.adhanFull,
      ]);
      expect(AlertSound.values.map((s) => s.id).toSet(), {'ping', 'adhanShort', 'adhanFull'});
      expect(AlertSound.ping.label, 'Ping');
      expect(AlertSound.adhanShort.label, 'Short adhan');
      expect(AlertSound.adhanFull.label, 'Full adhan');
      expect(AlertSound.adhanShort.description, contains('Allahu akbar, Allahu akbar'));
      expect(AlertSound.adhanShort.description, contains('opening takbir only'));
      expect(AlertSound.adhanFull.description, contains('complete call to prayer'));
      for (final option in AlertSound.values) {
        expect(option.id, isNotEmpty);
        expect(option.label, isNotEmpty);
        expect(option.description, isNotEmpty);
      }
    });

    test('fromId resolves ids and falls back to ping', () {
      expect(AlertSound.fromId('ping'), AlertSound.ping);
      expect(AlertSound.fromId('adhanShort'), AlertSound.adhanShort);
      expect(AlertSound.fromId('adhanFull'), AlertSound.adhanFull);
      expect(AlertSound.fromId('adhan'), AlertSound.ping);
      expect(AlertSound.fromId(null), AlertSound.ping);
      expect(AlertSound.fromId(''), AlertSound.ping);
    });

    test('AppSettings defaults to ping, round-trips and validates', () {
      expect(const AppSettings().alertSound, AlertSound.ping);
      expect(const AppSettings().toJson()['alertSound'], 'ping');

      for (final sound in AlertSound.values) {
        final settings = AppSettings(alertSound: sound);
        final restored = AppSettings.fromJson(
          jsonDecode(jsonEncode(settings.toJson())) as Map<String, dynamic>,
        );
        expect(restored.alertSound, sound);
        expect(restored.toJson()['alertSound'], sound.id);
      }

      expect(
        AppSettings.fromJson({'alertSound': 'not-a-sound'}).alertSound,
        AlertSound.ping,
      );
      expect(AppSettings.fromJson({'alertSound': 7}).alertSound, AlertSound.ping);
      expect(
        const AppSettings().copyWith(alertSound: AlertSound.adhanFull).alertSound,
        AlertSound.adhanFull,
      );
      expect(
        const AppSettings(alertSound: AlertSound.adhanShort).copyWith().alertSound,
        AlertSound.adhanShort,
      );
    });

    test('AdhanVoice defaults to classic, round-trips and falls back safely', () {
      expect(AdhanVoice.values.map((v) => v.id).toSet(), {'classic', 'beautiful', 'sabah'});
      expect(AdhanVoice.fromId('sabah'), AdhanVoice.sabah);
      expect(AdhanVoice.fromId('nope'), AdhanVoice.classic);
      expect(AdhanVoice.fromId(null), AdhanVoice.classic);
      expect(const AppSettings().adhanVoice, AdhanVoice.classic);
      expect(const AppSettings().toJson()['adhanVoice'], 'classic');

      for (final voice in AdhanVoice.values) {
        final restored = AppSettings.fromJson(
          jsonDecode(jsonEncode(AppSettings(adhanVoice: voice).toJson()))
              as Map<String, dynamic>,
        );
        expect(restored.adhanVoice, voice);
        expect(voice.label, isNotEmpty);
        expect(voice.description, isNotEmpty);
      }
      expect(AppSettings.fromJson({'adhanVoice': 'nope'}).adhanVoice, AdhanVoice.classic);
      expect(AppSettings.fromJson({'adhanVoice': 3}).adhanVoice, AdhanVoice.classic);
      expect(
        const AppSettings().copyWith(adhanVoice: AdhanVoice.beautiful).adhanVoice,
        AdhanVoice.beautiful,
      );
      // Classic keeps the original resource names existing installs use.
      expect(AdhanVoice.classic.rawShort, kRawSoundAdhanShort);
      expect(AdhanVoice.classic.rawFull, kRawSoundAdhanFull);
      expect(AdhanVoice.classic.iosShort, kIosSoundAdhanShort);
    });

    test('sound resource name constants match the bundled files', () {
      expect(kRawSoundPing, 'ping');
      expect(kRawSoundAdhanShort, 'adhan_short');
      expect(kRawSoundAdhanFull, 'adhan_full');
      expect(File('android/app/src/main/res/raw/$kRawSoundPing.wav').existsSync(), isTrue);
      expect(File('android/app/src/main/res/raw/$kRawSoundAdhanShort.mp3').existsSync(), isTrue);
      expect(File('android/app/src/main/res/raw/$kRawSoundAdhanFull.mp3').existsSync(), isTrue);
      expect(kIosSoundPing, 'ping.wav');
      expect(kIosSoundAdhanShort, 'adhan_short.caf');
      expect(kIosSoundAdhanFull, 'adhan_full.caf');
      for (final name in [kIosSoundPing, kIosSoundAdhanShort, kIosSoundAdhanFull]) {
        expect(File('ios/Runner/$name').existsSync(), isTrue, reason: name);
      }
    });
  });
}
