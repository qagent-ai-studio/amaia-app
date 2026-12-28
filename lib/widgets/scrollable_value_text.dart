import 'package:flutter/material.dart';

class ScrollableValueText extends StatelessWidget {
  const ScrollableValueText(this.value, {super.key, required this.style});

  final String value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Text(value, style: style, softWrap: false),
    );
  }
}
