import 'package:flutter/material.dart';

enum SplitButtonSize { regular, small }

class SplitButton<T> extends StatelessWidget {
  const SplitButton({
    required this.label,
    required this.icon,
    required this.actionTooltip,
    required this.menuTooltip,
    required this.onPressed,
    required this.items,
    required this.onSelected,
    this.selectedValue,
    this.size = SplitButtonSize.regular,
    super.key,
  });

  final String label;
  final IconData icon;
  final String actionTooltip;
  final String menuTooltip;
  final VoidCallback onPressed;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;
  final T? selectedValue;
  final SplitButtonSize size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isSmall = size == SplitButtonSize.small;
    final height = isSmall ? 40.0 : 48.0;

    return Material(
      borderRadius: BorderRadius.circular(isSmall ? 12 : 16),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: actionTooltip,
            child: InkWell(
              onTap: onPressed,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: isSmall ? 8 : 12),
                child: SizedBox(
                  height: height,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        color: colors.onPrimaryContainer,
                        size: isSmall ? 16 : 18,
                      ),
                      SizedBox(width: isSmall ? 6 : 8),
                      Text(
                        label,
                        style: (isSmall
                                ? Theme.of(context).textTheme.labelMedium
                                : Theme.of(context).textTheme.labelLarge)
                            ?.copyWith(color: colors.onPrimaryContainer),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: 1,
            height: isSmall ? 22 : 28,
            color: colors.primary,
          ),
          PopupMenuButton<T>(
            tooltip: menuTooltip,
            initialValue: selectedValue,
            onSelected: onSelected,
            itemBuilder: (context) => items,
            child: SizedBox(
              width: isSmall ? 36 : 40,
              height: height,
              child: Icon(
                Icons.arrow_drop_down,
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
