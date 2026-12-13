import 'package:flutter/material.dart';

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.showCheckmark = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    super.key,
  });

  final Widget label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final bool showCheckmark;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(2),
      child: FilterChip(
        label: label,
        selected: selected,
        onSelected: onSelected,
        showCheckmark: showCheckmark,
        padding: padding,
        side: BorderSide.none,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      ),
    );
  }
}
