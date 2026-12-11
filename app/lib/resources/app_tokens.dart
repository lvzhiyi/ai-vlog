import 'package:flutter/material.dart';

abstract final class AppTokens {
  static const canvas = Color(0xfff5f7fa),
      ink = Color(0xff111318),
      blue = Color(0xff8fd2ff),
      ice = Color(0xffe8f4ff),
      azure = Color(0xff1e74d2),
      muted = Color(0xff6b7280),
      box = Color(0xfff4f7fb);
  static const hero = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [blue, Color(0xff6ec0ff)],
  );
  static const mist = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x708accff), Color(0x33bde4ff), Color(0x00f5f7fa)],
  );
  static const night = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xff162231), Color(0xd92d4e72), Color(0x598accff), canvas],
  );
  static const shadow = BoxShadow(
    color: Color(0x0c0f1c2e),
    blurRadius: 20,
    offset: Offset(0, 4),
  );
  static const cardRadius = 24.0, sheetRadius = 30.0;
}
