import 'package:material_ui/material_ui.dart';
import '../../theme/app_colors.dart';

class CustomDropdownField extends StatelessWidget {
  final String label;
  final String hint;
  final String? value;
  final List<String> items;
  final Map<String, Widget>? itemLeading;
  final void Function(String?)? onChanged;
  final String? Function(String?)? validator;
  final double bottomPadding;

  const CustomDropdownField({
    super.key,
    required this.label,
    required this.hint,
    required this.items,
    this.itemLeading,
    this.value,
    this.onChanged,
    this.validator,
    this.bottomPadding = 16.0,
  });

  @override
  Widget build(BuildContext context) {
    final uniqueItems = items.toSet().toList();
    final effectiveValue =
        (value != null && uniqueItems.contains(value)) ? value : null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: FormField<String>(
        key: ValueKey(effectiveValue),
        validator: validator,
        initialValue: effectiveValue,
        builder: (FormFieldState<String> state) {
          final currentValue =
              (state.value != null && uniqueItems.contains(state.value))
                  ? state.value
                  : null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: primaryGreen,
                  fontSize: 14,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: state.hasError ? Colors.redAccent : primaryGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.only(bottom: 4),
                child: Container(
                  decoration: BoxDecoration(
                    color: inputBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: state.hasError ? Colors.redAccent : primaryGreen,
                      width: 2,
                    ),
                  ),
                  child: DropdownButtonFormField<String>(
                    key: ValueKey(currentValue),
                    initialValue: currentValue,
                    isExpanded: true,
                    dropdownColor: appBarBg,
                    onChanged: (newValue) {
                      state.didChange(newValue);
                      if (onChanged != null) {
                        onChanged!(newValue);
                      }
                    },
                    icon: Icon(
                      Icons.keyboard_arrow_down,
                      color: state.hasError ? Colors.redAccent : primaryGreen,
                    ),
                    style: const TextStyle(
                      color: primaryGreen,
                      fontSize: 15,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: TextStyle(
                        color: primaryGreen.withValues(alpha: 0.5),
                        fontSize: 15,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                    items: uniqueItems.map((String item) {
                      final leading = itemLeading?[item];
                      return DropdownMenuItem<String>(
                        value: item,
                        child: leading == null
                            ? Text(
                                item,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  leading,
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      item,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              if (state.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 16),
                  child: Text(
                    state.errorText ?? '',
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 12,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
