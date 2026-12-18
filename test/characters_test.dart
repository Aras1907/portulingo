import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/characters/characters.dart';
import 'package:portulingo/sfx.dart';

const _out = '/tmp/claude-1000/s/050009436548/scratchpad/chars';

Future<void> _save(WidgetTester t, GlobalKey key, String name, {double ratio = 1}) async {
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
    expect(all.keys.length, 7);
    for (final e in all.entries) {
      final b = e.value.buffer.asByteData();
      expect(String.fromCharCodes(e.value.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(e.value.sublist(8, 12)), 'WAVE');
      expect(b.getUint32(4, Endian.little), e.value.length - 8, reason: e.key);
      expect(b.getUint32(40, Endian.little), e.value.length - 44, reason: e.key);
      expect(b.getUint16(34, Endian.little), 16);
      expect(e.value.length - 44, inInclusiveRange(2000, 22050 * 2 * 2), reason: e.key);
      expect(b.getInt16(44, Endian.little).abs(), lessThan(3000), reason: 'no click at start');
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
        await t.pumpWidget(MaterialApp(home: CharacterView(c, mood: m, size: 100)));
        await t.pump(const Duration(milliseconds: 700));
        expect(t.takeException(), isNull, reason: '$c $m');
      }
    }
    await t.pumpWidget(const MaterialApp(home: SpeechBubble(child: Text('Olá!'))));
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
      await t.pumpWidget(MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: k,
            child: ColoredBox(
              color: const Color(0xFFF4F7FF),
              child: SizedBox(
                width: 1024,
                child: Wrap(children: [for (final m in Mood.values) CharacterView(c, mood: m, size: 256)]),
              ),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 500));
      await _save(t, k, c.id);
    }
  });

  // Run with ICONS=1 to regenerate android launcher icons.
  testWidgets('launcher icons', (t) async {
    if (Platform.environment['ICONS'] != '1') return;
    const sizes = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192};
    await t.runAsync(() async {
      for (final e in sizes.entries) {
        final s = e.value.toDouble();
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, s, s), Radius.circular(s * 0.22)),
          Paint()
            ..shader = ui.Gradient.linear(Offset.zero, Offset(0, s), const [Color(0xFF3C8CF0), Color(0xFF1F6FD9)]),
        );
        canvas.save();
        canvas.clipRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, s, s), Radius.circular(s * 0.22)));
        canvas.translate(-s * 0.025, -s * 0.06);
        CharacterPainter(Cast.galo, Mood.happy, const AlwaysStoppedAnimation(0), shadow: false)
            .paint(canvas, Size.square(s * 1.05));
        canvas.restore();
        final img = await rec.endRecording().toImage(e.value, e.value);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        await File('android/app/src/main/res/mipmap-${e.key}/ic_launcher.png').writeAsBytes(data!.buffer.asUint8List());
        if (e.key == 'xxxhdpi') await File('$_out/icon192.png').writeAsBytes(data.buffer.asUint8List());
      }
    });
  });

  // Run with STORE=1 to render the Play Store icon (store/icon-512.png) and large character art for store graphics.
  testWidgets('store art', (t) async {
    if (Platform.environment['STORE'] != '1') return;
    Future<void> paint(String path, int w, int h, void Function(Canvas) draw) async {
      final rec = ui.PictureRecorder();
      draw(Canvas(rec));
      final img = await rec.endRecording().toImage(w, h);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      await File(path).create(recursive: true);
      await File(path).writeAsBytes(data!.buffer.asUint8List());
    }

    await t.runAsync(() async {
      // Play masks the icon itself, so it's a full square.
      await paint('store/icon-512.png', 512, 512, (c) {
        const s = 512.0;
        c.drawRect(const Rect.fromLTWH(0, 0, s, s),
            Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, s), const [Color(0xFF3C8CF0), Color(0xFF1F6FD9)]));
        c.translate(-s * 0.025, -s * 0.06);
        CharacterPainter(Cast.galo, Mood.happy, const AlwaysStoppedAnimation(0), shadow: false).paint(c, const Size.square(s * 1.05));
      });
      for (final cast in Cast.values) {
        await paint('$_out/store/${cast.id}.png', 600, 600, (c) {
          CharacterPainter(cast, cast == Cast.galo ? Mood.celebrate : Mood.happy, const AlwaysStoppedAnimation(0), shadow: false)
              .paint(c, const Size.square(600));
        });
      }
    });
  });
}
