import 'package:flutter/material.dart';

enum Cast { galo, lurdes, tiago, ines, manuel, rita, bolacha }

enum Mood { idle, happy, sad, thinking, talking, celebrate, sleepy }

extension CastInfo on Cast {
  String get id => name;

  String get displayName => switch (this) {
        Cast.galo => 'Galo',
        Cast.lurdes => 'Avó Lurdes',
        Cast.tiago => 'Tiago',
        Cast.ines => 'Inês',
        Cast.manuel => 'Sr. Manuel',
        Cast.rita => 'Rita',
        Cast.bolacha => 'Bolacha',
      };

  Color get color => switch (this) {
        Cast.galo => const Color(0xFFE5484D),
        Cast.lurdes => const Color(0xFFC2566B),
        Cast.tiago => const Color(0xFFC8352B),
        Cast.ines => const Color(0xFFF28AA0),
        Cast.manuel => const Color(0xFF1F6FD9),
        Cast.rita => const Color(0xFF7A2E4D),
        Cast.bolacha => const Color(0xFFF59A2B),
      };
}

Cast castFromId(String id) =>
    Cast.values.firstWhere((c) => c.name == id, orElse: () => Cast.galo);
