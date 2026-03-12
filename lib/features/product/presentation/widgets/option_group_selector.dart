import 'package:flutter/material.dart';
import '../../data/models/product_detail_model.dart';

/// Sélecteur pour un groupe d'options (produit customizable).
/// Supporte radio (max=1) et multi-select (max>1).
class OptionGroupSelector extends StatelessWidget {
  final OptionGroupModel group;
  final Set<int> selected;
  final void Function(int optionId) onToggle;

  const OptionGroupSelector({
    super.key,
    required this.group,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── En-tête du groupe ──────────────────────────────────────────
        Row(
          children: [
            Expanded(
              child: Text(
                _capitalize(group.groupName),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            // Badge "Obligatoire" ou "Optionnel"
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: group.isRequired
                    ? cs.primary.withValues(alpha: 0.10)
                    : cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                group.isRequired ? 'Obligatoire' : 'Optionnel',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: group.isRequired
                      ? cs.primary
                      : cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
              ),
            ),
            if (!group.isRadio)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text(
                  'max ${group.maxOptions}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 10),

        // ── Liste des options ──────────────────────────────────────────
        ...group.options.map(
          (opt) => _OptionTile(
            option: opt,
            isSelected: selected.contains(opt.id),
            isRadio: group.isRadio,
            devise: '', // la devise est affichée directement
            onTap: () => onToggle(opt.id),
          ),
        ),
      ],
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _OptionTile extends StatelessWidget {
  final OptionModel option;
  final bool isSelected;
  final bool isRadio;
  final String devise;
  final VoidCallback onTap;

  const _OptionTile({
    required this.option,
    required this.isSelected,
    required this.isRadio,
    required this.devise,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? cs.primary.withValues(alpha: 0.08)
              : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? cs.primary : cs.outlineVariant,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            // Icône radio / checkbox
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: isRadio ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: isRadio ? null : BorderRadius.circular(5),
                border: Border.all(
                  color: isSelected ? cs.primary : cs.outline,
                  width: isSelected ? 5 : 1.5,
                ),
                color: isSelected ? cs.primary : Colors.transparent,
              ),
              child: isSelected && !isRadio
                  ? Icon(Icons.check, size: 12, color: cs.onPrimary)
                  : null,
            ),

            const SizedBox(width: 12),

            // Nom de l'option
            Expanded(
              child: Text(
                option.name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? cs.onSurface : cs.onSurfaceVariant,
                ),
              ),
            ),

            // Prix additionnel
            if (option.price > 0)
              Text(
                '+${option.price.toStringAsFixed(2)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isSelected ? cs.primary : cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),

            // Stock faible
            if (option.stock <= 5 && option.stock > 0)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  'reste ${option.stock}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.error,
                    fontSize: 10,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
