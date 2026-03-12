import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../data/models/product_detail_model.dart';

// ── Sélecteur de couleur ──────────────────────────────────────────────────────

class ColorSelector extends StatelessWidget {
  final List<ColorImageModel> colors;
  final int? selectedColorId;
  final void Function(int colorId) onSelect;

  const ColorSelector({
    super.key,
    required this.colors,
    required this.selectedColorId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête
        Row(
          children: [
            Text(
              'Couleur',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (selectedColorId != null)
              Builder(builder: (context) {
                final name = colors
                    .where((c) => c.colorId == selectedColorId)
                    .map((c) => c.colorName)
                    .firstOrNull;
                if (name == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    '— $name',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: colors.map((color) {
            final isSelected = color.colorId == selectedColorId;
            return GestureDetector(
              onTap: () => onSelect(color.colorId),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? cs.primary : Colors.transparent,
                    width: 2,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: cs.primary.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ]
                      : [],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CachedNetworkImage(
                    imageUrl: color.imagePath,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => _colorFallback(color),
                    errorWidget: (_, __, ___) => _colorFallback(color),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _colorFallback(ColorImageModel color) {
    final c = _hexToColor(color.colorCode);
    return Container(
      color: c,
      child: c == Colors.white
          ? Center(
              child: Icon(Icons.circle_outlined,
                  size: 20, color: Colors.grey.shade300),
            )
          : null,
    );
  }

  Color _hexToColor(String hex) {
    try {
      final clean = hex.replaceFirst('#', '');
      final val = int.parse(
        clean.length == 6 ? 'FF$clean' : clean,
        radix: 16,
      );
      return Color(val);
    } catch (_) {
      return Colors.grey;
    }
  }
}

// ── Sélecteur d'attribut (Size, etc.) ────────────────────────────────────────

class AttributeGroupSelector extends StatelessWidget {
  final AttributeGroupModel group;
  final int? selectedChildId;
  final void Function(int parentId, int childId) onSelect;

  const AttributeGroupSelector({
    super.key,
    required this.group,
    required this.selectedChildId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête
        Row(
          children: [
            Text(
              group.name,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (selectedChildId != null)
              Builder(builder: (context) {
                final val = group.values
                    .where((v) => v.childId == selectedChildId)
                    .map((v) => v.value)
                    .firstOrNull;
                if (val == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    '— $val',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: group.values.map((attr) {
            final isSelected = attr.childId == selectedChildId;
            return GestureDetector(
              onTap: () => onSelect(group.parentId, attr.childId),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? cs.primary : cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? cs.primary : cs.outlineVariant,
                    width: 1.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: cs.primary.withValues(alpha: 0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          )
                        ]
                      : [],
                ),
                child: Text(
                  attr.value,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isSelected ? cs.onPrimary : cs.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
