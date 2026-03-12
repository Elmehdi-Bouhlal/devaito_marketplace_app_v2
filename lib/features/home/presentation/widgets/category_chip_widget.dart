import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../data/models/category_model.dart';

class CategoryChipWidget extends StatelessWidget {
  final CategoryModel? category; // null = "Tous"
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryChipWidget({
    super.key,
    this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isAll = category == null;

    // Couleurs adaptées au thème
    final bgColor = isSelected
        ? cs.primary
        : cs.surfaceContainerLow; // jamais Colors.white hardcodé
    final borderColor = isSelected
        ? cs.primary
        : cs.outlineVariant; // bordure subtile en dark mode
    final iconColor = isSelected ? cs.onPrimary : cs.primary;
    final labelColor = isSelected ? cs.onPrimary : cs.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: cs.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon / image
            if (isAll)
              Icon(Icons.grid_view_rounded, size: 16, color: iconColor)
            else if (category!.imageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: CachedNetworkImage(
                  imageUrl: category!.imageUrl!,
                  width: 18,
                  height: 18,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => Icon(
                    Icons.category_outlined,
                    size: 16,
                    color: iconColor,
                  ),
                ),
              )
            else
              Icon(Icons.category_outlined, size: 16, color: iconColor),

            const SizedBox(width: 6),

            // Label
            Text(
              isAll ? 'Tous' : category!.name,
              style: theme.textTheme.labelLarge?.copyWith(
                color: labelColor,
                fontSize: 13,
              ),
            ),

            // Chevron indicator for categories with subcategories
            if (!isAll && category!.hasChildren) ...[
              const SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, size: 14, color: iconColor),
            ],
          ],
        ),
      ),
    );
  }
}
