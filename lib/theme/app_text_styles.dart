import 'package:flutter/material.dart';

abstract final class AppTextStyles {
  static const double bodySize = 16;
  static const double secondarySize = 14;

  static const TextStyle body = TextStyle(fontSize: bodySize);
  static const TextStyle bodyStrong =
      TextStyle(fontSize: bodySize, fontWeight: FontWeight.w600);
  static const TextStyle secondary = TextStyle(fontSize: secondarySize);
  static const TextStyle secondaryStrong =
      TextStyle(fontSize: secondarySize, fontWeight: FontWeight.w600);
  static const TextStyle mono =
      TextStyle(fontSize: secondarySize, fontFamily: 'monospace');
  static const TextStyle titleSmall =
      TextStyle(fontSize: 18, fontWeight: FontWeight.w700);
  static const TextStyle title =
      TextStyle(fontSize: 20, fontWeight: FontWeight.w700);
  static const TextStyle heading =
      TextStyle(fontSize: 22, fontWeight: FontWeight.w600);
  static const TextStyle headline = TextStyle(
      fontSize: 25, fontWeight: FontWeight.w300, letterSpacing: -0.5);
  static const TextStyle display =
      TextStyle(fontSize: 28, fontWeight: FontWeight.w800);
  static const TextStyle displayLarge =
      TextStyle(fontSize: 32, fontWeight: FontWeight.w800);

  static const List<TextStyle> bodyStyles = [body, bodyStrong];
  static const List<TextStyle> secondaryStyles = [
    secondary,
    secondaryStrong,
    mono,
  ];
  static const List<TextStyle> largeStyles = [
    titleSmall,
    title,
    heading,
    headline,
    display,
    displayLarge,
  ];
}
