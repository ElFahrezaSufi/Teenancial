import 'package:material_ui/material_ui.dart';
import '../../theme/app_colors.dart';

class CustomFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final bool expand;

  const CustomFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final textWidget = Text(
      label,
      maxLines: expand ? 1 : null,
      softWrap: !expand,
      style: TextStyle(
        color: selected ? Colors.white : primaryGreen,
        fontSize: 13,
        fontFamily: 'Inter',
        fontWeight: FontWeight.w600,
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: primaryGreen, width: 1.5),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            splashColor: (selected ? Colors.white : primaryGreen)
                .withValues(alpha: 0.18),
            highlightColor: (selected ? Colors.white : primaryGreen)
                .withValues(alpha: 0.08),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: 40,
                minWidth: expand ? 0 : 48,
              ),
              child: Padding(
                padding: padding,
                child: Center(
                  widthFactor: expand ? null : 1,
                  heightFactor: 1,
                  child: expand
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          child: textWidget,
                        )
                      : textWidget,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
