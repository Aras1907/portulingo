import 'dart:io';

import 'package:portulingo_server/src/app.dart';
import 'package:portulingo_server/src/db.dart';
import 'package:portulingo_server/src/jwt.dart';
import 'package:shelf/shelf_io.dart' as io;

Future<void> main() async {
  final env = Platform.environment;
  final db = openDb(env['DB_PATH'] ?? './data/portulingo.db');
  final handler = buildHandler(db: db, trustProxy: env['TRUST_PROXY'] == '1',
      flyProxy: env.containsKey('FLY_APP_NAME'),
      social: SocialConfig.fromEnv(env));
  final server = await io.serve(
      handler, env['HOST'] ?? '0.0.0.0', int.tryParse(env['PORT'] ?? '') ?? 8080);
  server.idleTimeout = const Duration(seconds: 30);
  stdout.writeln('portulingo server on ${server.address.address}:${server.port}');
  for (final s in [ProcessSignal.sigint, ProcessSignal.sigterm]) {
    s.watch().listen((_) {
      server.close(force: true);
      db.dispose();
      exit(0);
    });
  }
}
