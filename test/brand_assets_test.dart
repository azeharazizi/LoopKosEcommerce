import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';

(int, int) readPngSize(File file) {
  final bytes = file.readAsBytesSync();
  final view = ByteData.sublistView(bytes);
  expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
  return (view.getUint32(16), view.getUint32(20));
}

Future<double> measureMaxRadialRatio(File pngFile) async {
  final codec = await ui.instantiateImageCodec(pngFile.readAsBytesSync());
  final frame = await codec.getNextFrame();
  final img = frame.image;
  final rgba = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  final w = img.width;
  final h = img.height;
  final cx = w / 2.0;
  final cy = h / 2.0;
  var maxDist = 0.0;

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final alpha = rgba.getUint8((y * w + x) * 4 + 3);
      if (alpha > 8) {
        final dx = (x + 0.5) - cx;
        final dy = (y + 0.5) - cy;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d > maxDist) maxDist = d;
      }
    }
  }
  img.dispose();
  return maxDist / w;
}

void main() {
  test('Flutter logo assets are registered in pubspec.yaml and are 512x512 PNGs', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/images/loopkos_logo.png'));
    expect(pubspec, contains('assets/images/loopkos_logo_splash.png'));

    for (final path in [
      'assets/images/loopkos_logo.png',
      'assets/images/loopkos_logo_splash.png',
    ]) {
      final f = File(path);
      expect(f.existsSync(), isTrue, reason: 'Missing $path');
      expect(readPngSize(f), (512, 512));
    }
  });

  test('Android adaptive icons, mipmaps, and dark splash XML resources are configured', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const densities = {
      'mdpi': (48, 108, 288),
      'hdpi': (72, 162, 432),
      'xhdpi': (96, 216, 576),
      'xxhdpi': (144, 324, 864),
      'xxxhdpi': (192, 432, 1152),
    };

    for (final entry in densities.entries) {
      final d = entry.key;
      final (legacySize, fgSize, a12Size) = entry.value;
      expect(
        readPngSize(File('android/app/src/main/res/mipmap-$d/ic_launcher.png')),
        (legacySize, legacySize),
      );
      expect(
        readPngSize(File('android/app/src/main/res/mipmap-$d/ic_launcher_round.png')),
        (legacySize, legacySize),
      );
      expect(
        readPngSize(File('android/app/src/main/res/mipmap-$d/ic_launcher_foreground.png')),
        (fgSize, fgSize),
      );
      expect(
        readPngSize(File('android/app/src/main/res/drawable-$d/android12_splash_icon.png')),
        (a12Size, a12Size),
      );
    }

    final colorsXml = File('android/app/src/main/res/values/colors.xml').readAsStringSync();
    expect(colorsXml, contains('#FFFFFF'));
    expect(colorsXml, contains('#060B14'));

    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher_round"'));

    for (final v31Path in [
      'android/app/src/main/res/values-v31/styles.xml',
      'android/app/src/main/res/values-night-v31/styles.xml',
    ]) {
      final xml = File(v31Path).readAsStringSync();
      expect(xml, contains('windowSplashScreenBackground'));
      expect(xml, contains('@color/splash_background'));
      expect(xml, contains('@drawable/android12_splash_icon'));
    }

    final assetReport = jsonDecode(
      File('assets/images/.brand_asset_metrics.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(assetReport['maxWhiteFringeAlpha'], equals(0));
    expect((assetReport['adaptiveSafeZoneRatio'] as num) <= 0.60, isTrue);
    expect((assetReport['android12SafeZoneRatio'] as num) <= 0.55, isTrue);

    final fgMaxRadial = await measureMaxRadialRatio(
      File('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png'),
    );
    expect(
      fgMaxRadial,
      lessThanOrEqualTo(33.0 / 108.0),
      reason: 'Adaptive icon foreground pixels must stay inside 66dp/108dp safe circle',
    );
  });

  test('LoopKos wordmark PNG is registered, 960px wide, and free of white fringe', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/images/loopkos_wordmark.png'));

    final wordmark = File('assets/images/loopkos_wordmark.png');
    expect(wordmark.existsSync(), isTrue);
    final (w, h) = readPngSize(wordmark);
    expect(w, 960);
    expect(h, inInclusiveRange(300, 440));

    final assetReport = jsonDecode(
      File('assets/images/.brand_asset_metrics.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(assetReport['wordmarkMaxWhiteFringeAlpha'], equals(0));
  });
}
