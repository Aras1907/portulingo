import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/characters/characters.dart';
import 'package:portulingo/sfx.dart';

import 'icon_art.dart';

const _out = '/tmp/claude-1000/s/050009436548/scratchpad/chars';

Future<void> _save(
  WidgetTester t,
  GlobalKey key,
  String name, {
  double ratio = 1,
}) async {
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: ratio);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    await Directory(_out).create(recursive: true);
    await File('$_out/$name.png').writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  test('sfx WAV headers and lengths', () {
    final all = Sfx.buildAll();
    expect(all.keys.length, 16);
    for (final e in all.entries) {
      final b = e.value.buffer.asByteData();
      expect(String.fromCharCodes(e.value.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(e.value.sublist(8, 12)), 'WAVE');
      expect(b.getUint32(4, Endian.little), e.value.length - 8, reason: e.key);
      expect(
        b.getUint32(40, Endian.little),
        e.value.length - 44,
        reason: e.key,
      );
      expect(b.getUint16(34, Endian.little), 16);
      expect(
        e.value.length - 44,
        inInclusiveRange(2000, 44100 * 2 * 3),
        reason: e.key,
      );
      expect(
        b.getInt16(44, Endian.little).abs(),
        lessThan(3000),
        reason: 'no click at start',
      );
    }
  });

  test('castFromId', () {
    expect(castFromId('lurdes'), Cast.lurdes);
    expect(castFromId('nope'), Cast.galo);
    expect(Cast.rita.id, 'rita');
  });

  testWidgets('every Cast x Mood builds and animates', (t) async {
    for (final c in Cast.values) {
      for (final m in Mood.values) {
        await t.pumpWidget(
          MaterialApp(home: CharacterView(c, mood: m, size: 100)),
        );
        await t.pump(const Duration(milliseconds: 700));
        expect(t.takeException(), isNull, reason: '$c $m');
      }
    }
    await t.pumpWidget(
      const MaterialApp(home: SpeechBubble(child: Text('Olá!'))),
    );
    await t.pumpWidget(const MaterialApp(home: SizedBox()));
  });

  testWidgets('render sheets', (t) async {
    t.view.physicalSize = const Size(1100, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    await t.pumpWidget(MaterialApp(home: CharacterGallery(boundaryKey: key)));
    await t.pump(const Duration(milliseconds: 500));
    await _save(t, key, 'gallery');

    for (final c in Cast.values) {
      final k = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: k,
              child: ColoredBox(
                color: const Color(0xFFF4F7FF),
                child: SizedBox(
                  width: 1024,
                  child: Wrap(
                    children: [
                      for (final m in Mood.values)
                        CharacterView(c, mood: m, size: 256),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 500));
      await _save(t, k, c.id);
    }
  });

  // Run with ICONS=1 to regenerate the launcher, web and store icons from icon_art.dart.
  testWidgets('launcher icons', (t) async {
    if (Platform.environment['ICONS'] != '1') return;
    Future<void> png(String path, int size, void Function(Canvas) draw) async {
      final rec = ui.PictureRecorder();
      draw(Canvas(rec));
      final img = await rec.endRecording().toImage(size, size);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      await File(path).writeAsBytes(data!.buffer.asUint8List());
    }

    await t.runAsync(() async {
      const density = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0};
      for (final MapEntry(key: d, value: k) in density.entries) {
        final dir = 'android/app/src/main/res/mipmap-$d';
        await png('$dir/ic_launcher.png', (48 * k).round(), (c) => paintIcon(c, 48 * k, radius: .22));
        await png('$dir/ic_launcher_round.png', (48 * k).round(), (c) => paintIcon(c, 48 * k, radius: .5));
        // Android 8+: the launcher masks this layer to its own shape. The background is a drawable.
        for (final mono in [false, true]) {
          await png('$dir/ic_launcher_${mono ? 'monochrome' : 'foreground'}.png', (108 * k).round(), (c) {
            c.scale(1.08 * k);
            paintIconGalo(c, mono: mono);
          });
        }
      }
      for (final s in [192, 512]) {
        await png('web/icons/Icon-$s.png', s, (c) => paintIcon(c, s.toDouble(), radius: .22));
        await png('web/icons/Icon-maskable-$s.png', s, (c) => paintIcon(c, s.toDouble(), zoom: 1.25));
      }
      await png('web/favicon.png', 64, (c) => paintIcon(c, 64, radius: .22));
      await png('web_public/icon.png', 192, (c) => paintIcon(c, 192, radius: .22));
      await png('store/icon-512.png', 512, (c) => paintIcon(c, 512)); // Play rounds it itself
    });
  });

  // Run with STORE=1 to render large character art for store graphics.
  testWidgets('store art', (t) async {
    if (Platform.environment['STORE'] != '1') return;
    Future<void> paint(
      String path,
      int w,
      int h,
      void Function(Canvas) draw,
    ) async {
      final rec = ui.PictureRecorder();
      draw(Canvas(rec));
      final img = await rec.endRecording().toImage(w, h);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      await File(path).create(recursive: true);
      await File(path).writeAsBytes(data!.buffer.asUint8List());
    }

    await t.runAsync(() async {
      for (final cast in Cast.values) {
        await paint('$_out/store/${cast.id}.png', 600, 600, (c) {
          CharacterPainter(
            cast,
            cast == Cast.galo ? Mood.celebrate : Mood.happy,
            const AlwaysStoppedAnimation(0),
            shadow: false,
          ).paint(c, const Size.square(600));
        });
      }
    });
  });
}
