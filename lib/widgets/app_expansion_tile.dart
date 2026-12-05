import 'package:flutter/material.dart';

class AppExpansionTile extends StatelessWidget {
  const AppExpansionTile({
    required this.title,
    required this.children,
    this.subtitle,
    this.initiallyExpanded = false,
    super.key,
  });

  final Widget title;
  final Widget? subtitle;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      key: key,
      title: title,
      subtitle: subtitle,
      initiallyExpanded: initiallyExpanded,
      shape: const Border(),
      collapsedShape: const Border(),
      children: children,
    );
  }
}
