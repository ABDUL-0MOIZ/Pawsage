import 'package:flutter/material.dart';

/// Icons aur chips ke halke rang (background + icon ka rang).
class Accent {
  const Accent(this.background, this.foreground);

  final Color background;
  final Color foreground;

  static const green = Accent(Color(0xFFE3F1EC), Color(0xFF1B7F5C));
  static const amber = Accent(Color(0xFFFFF1DC), Color(0xFFE08A00));
  static const blue = Accent(Color(0xFFE6F0FD), Color(0xFF2F6FDE));
  static const violet = Accent(Color(0xFFECE9FD), Color(0xFF5B4BD6));
  static const rose = Accent(Color(0xFFFDEAEA), Color(0xFFD64545));
  static const gold = Accent(Color(0xFFFFF4D6), Color(0xFFB8860B));
}

