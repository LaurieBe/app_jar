import 'package:flutter/material.dart';

class CharacteristicCard extends StatelessWidget {
  const CharacteristicCard({
    required this.icon,
    required this.label,
    required this.value,
    this.minHeight,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final double? minHeight;

  @override
  Widget build(BuildContext context) {
    final minHeight = this.minHeight;
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = MediaQuery.of(context).size.width > 600
        ? textTheme.titleLarge
        : textTheme.titleSmall;

    final content = Row(
      children: [
        Expanded(child: Icon(icon)),
        Expanded(
          flex: 3,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: DefaultTextStyle.of(context)
                    .style
                    .apply(fontSizeFactor: 0.7),
              ),
              Text(value, style: valueStyle),
            ],
          ),
        ),
      ],
    );

    return Card(
      child: minHeight == null
          ? content
          : ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: content,
            ),
    );
  }
}
