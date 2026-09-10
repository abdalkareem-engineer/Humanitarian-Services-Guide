import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

/// A single service category, with its display label, icon, and color.
/// Used by the category picker (Add Service) and the category filter
/// (Services list) so both stay visually consistent.
class CategoryOption {
  final String id;
  final String label;
  final IconData icon;
  final Color color;

  const CategoryOption(this.id, this.label, this.icon, this.color);
}

/// Builds the fixed list of service categories. Kept as a function
/// (not a static const list) because labels come from [AppLocalizations],
/// which is only available at build time via [context].
List<CategoryOption> buildCategoryOptions(AppLocalizations l10n) {
  return [
    CategoryOption('water', l10n.categoryWater, Icons.water_drop, Colors.blue),
    CategoryOption('food', l10n.categoryFood, Icons.restaurant, Colors.orange),
    CategoryOption(
      'medical',
      l10n.categoryMedical,
      Icons.medical_services,
      Colors.red,
    ),
    CategoryOption('internet', l10n.categoryInternet, Icons.wifi, Colors.teal),
    CategoryOption(
      'danger',
      l10n.categoryDanger,
      Icons.warning,
      Colors.deepOrange,
    ),
  ];
}

/// Color used for a service's status badge/marker, shared between the
/// map markers and the services list.
Color serviceStatusColor(String status) {
  switch (status) {
    case 'Working':
      return Colors.green;
    case 'Crowded':
      return Colors.orange;
    case 'Not Working':
      return Colors.red;
    default:
      return Colors.grey;
  }
}
