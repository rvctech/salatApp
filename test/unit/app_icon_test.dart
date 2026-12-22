import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Reads the PNG signature and IHDR chunk (dimensions + colour type).
/// Colour type 2 = RGB (opaque), 6 = RGBA (supports transparency).
({int width, int height, int colorType}) readPng(File file) {
  expect(file.existsSync(), isTrue, reason: file.path);
  final bytes = file.readAsBytesSync();
  expect(
    bytes.sublist(0, 8),
    [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
    reason: 'PNG signature: ${file.path}',
  );
  final data = ByteData.sublistView(bytes);
  expect(ascii.decode(bytes.sublist(12, 16)), 'IHDR', reason: file.path);
  return (
    width: data.getUint32(16),
    height: data.getUint32(20),
    colorType: bytes[25],
  );
}

void main() {
  const densities = <String, double>{
    'mdpi': 1.0,
    'hdpi': 1.5,
    'xhdpi': 2.0,
    'xxhdpi': 3.0,
    'xxxhdpi': 4.0,
  };
  const res = 'android/app/src/main/res';
  const iosIcons = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';

  group('Android launcher icon', () {
    test('legacy rounded and circular icons exist at every density', () {
      for (final entry in densities.entries) {
        final px = (48 * entry.value).round();
        for (final name in ['ic_launcher.png', 'ic_launcher_round.png']) {
          final file = File('$res/mipmap-${entry.key}/$name');
          final png = readPng(file);
          expect(png.width, px, reason: file.path);
          expect(png.height, px, reason: file.path);
          // Rounded/circular badges keep transparent corners.
          expect(png.colorType, 6, reason: file.path);
        }
      }
    });

    test('legacy icons are branded artwork, not the Flutter template logo', () {
      // The Flutter template's xxxhdpi icon is ~1.4 KB of flat shapes; the
      // branded gradient artwork is substantially larger and full-bleed.
      final xxxhdpi = File('$res/mipmap-xxxhdpi/ic_launcher.png');
      expect(xxxhdpi.lengthSync(), greaterThan(10000));
      final mdpi = File('$res/mipmap-mdpi/ic_launcher.png');
      expect(mdpi.lengthSync(), greaterThan(1000));
    });

    test('adaptive icon layers are supplied for API 26+', () {
      for (final entry in densities.entries) {
        final px = (108 * entry.value).round();
        for (final name in ['ic_launcher_foreground.png', 'ic_launcher_monochrome.png']) {
          final file = File('$res/mipmap-${entry.key}/$name');
          final png = readPng(file);
          expect(png.width, px, reason: file.path);
          expect(png.height, px, reason: file.path);
          // Transparent layer: foreground over the gradient background,
          // monochrome tinted by the launcher on Android 13+.
          expect(png.colorType, 6, reason: file.path);
        }
      }

      for (final name in ['ic_launcher.xml', 'ic_launcher_round.xml']) {
        final xml = File('$res/mipmap-anydpi-v26/$name').readAsStringSync();
        expect(xml, contains('<adaptive-icon'));
        expect(xml, contains('@drawable/ic_launcher_background'));
        expect(xml, contains('@mipmap/ic_launcher_foreground'));
        expect(xml, contains('<monochrome android:drawable="@mipmap/ic_launcher_monochrome"'));
      }
    });

    test('adaptive background uses the Salat teal gradient', () {
      final xml = File('$res/drawable/ic_launcher_background.xml').readAsStringSync();
      expect(xml, contains('<gradient'));
      expect(xml, contains('#14695F'));
      expect(xml, contains('#073632'));
      expect(xml, contains('#04161C'));
      expect(xml, contains('android:angle="315"'));
    });

    test('manifest points at the branded icon and round icon', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
      expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher_round"'));
      expect(manifest, contains('android:label="Salat"'));
    });
  });

  group('iOS launcher icon', () {
    test('every icon in Contents.json exists at the right size and is opaque', () {
      final contents = jsonDecode(
        File('$iosIcons/Contents.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final images = (contents['images'] as List).cast<Map<String, dynamic>>();
      expect(images, isNotEmpty);
      var checked = 0;
      for (final image in images) {
        final filename = image['filename'] as String?;
        if (filename == null) continue;
        final points = double.parse((image['size'] as String).split('x').first);
        final scale = double.parse((image['scale'] as String).replaceAll('x', ''));
        final px = (points * scale).round();
        final file = File('$iosIcons/$filename');
        final png = readPng(file);
        expect(png.width, px, reason: filename);
        expect(png.height, px, reason: filename);
        // App Store requires opaque icons without an alpha channel.
        expect(png.colorType, 2, reason: filename);
        checked++;
      }
      expect(checked, 19);
      // The 1024 marketing icon is the full-resolution master.
      final marketing = readPng(File('$iosIcons/Icon-App-1024x1024@1x.png'));
      expect(marketing.width, 1024);
      expect(marketing.height, 1024);
    });
  });

  group('Master artwork', () {
    test('opaque 1024 master and transparent adaptive foreground exist', () {
      final master = readPng(File('assets/icon/app_icon.png'));
      expect(master.width, 1024);
      expect(master.height, 1024);
      expect(master.colorType, 2);

      final foreground = readPng(File('assets/icon/app_icon_foreground.png'));
      expect(foreground.width, 1024);
      expect(foreground.height, 1024);
      expect(foreground.colorType, 6);
    });

    test('generator script is kept alongside the other dev tools', () {
      final script = File('tool/build_app_icon.py');
      expect(script.existsSync(), isTrue);
      final source = script.readAsStringSync();
      expect(source, contains('mipmap-anydpi-v26'));
      expect(source, contains('AppIcon.appiconset'));
      expect(source, contains('ic_launcher_monochrome.png'));
    });
  });

  group('Launch screen', () {
    test('Android launch window uses the branded deep teal colour', () {
      final colors = File('$res/values/colors.xml').readAsStringSync();
      expect(colors, contains('name="launch_background"'));
      expect(colors, contains('#04161C'));
      for (final variant in ['drawable', 'drawable-v21']) {
        final launch = File('$res/$variant/launch_background.xml').readAsStringSync();
        expect(launch, contains('@color/launch_background'), reason: variant);
        expect(launch, isNot(contains('@android:color/white')), reason: variant);
      }
    });

    test('iOS launch storyboard no longer flashes white', () {
      final storyboard = File('ios/Runner/Base.lproj/LaunchScreen.storyboard').readAsStringSync();
      expect(
        storyboard,
        isNot(contains('<color key="backgroundColor" red="1" green="1" blue="1" alpha="1"')),
      );
      expect(storyboard, contains('0.015686274509803921'));
      expect(storyboard, contains('0.086274509803921567'));
      expect(storyboard, contains('0.10980392156862745'));
    });
  });
}
