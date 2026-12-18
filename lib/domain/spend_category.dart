enum SpendCategory {
  fuel('fuel', 'Fuel'),
  food('food', 'Food'),
  snacks('snacks', 'Snacks'),
  bills('bills', 'Bills'),
  misc('misc', 'Misc');

  const SpendCategory(this.storageValue, this.label);
  final String storageValue;
  final String label;

  static SpendCategory fromStorage(String value) =>
      values.firstWhere((e) => e.storageValue == value, orElse: () => misc);

  /// Normalizes a built-in or user-created category name for storage in `spends.category`.
  static String normalizeStorage(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return misc.storageValue;
    final lower = trimmed.toLowerCase();
    for (final c in values) {
      if (c.storageValue == lower || c.label.toLowerCase() == lower) {
        return c.storageValue;
      }
    }
    return trimmed;
  }

  /// Display label for either a built-in storage key or a custom category name.
  static String labelFor(String storageValue) {
    final trimmed = storageValue.trim();
    if (trimmed.isEmpty) return misc.label;
    final lower = trimmed.toLowerCase();
    for (final c in values) {
      if (c.storageValue == lower || c.label.toLowerCase() == lower) {
        return c.label;
      }
    }
    return trimmed;
  }

  /// Returns default categories followed by unique custom categories in first-seen order.
  static List<String> mergeCategories(Iterable<String> usedCategories) {
    final result = <String>[for (final c in values) c.storageValue];
    final seenLower = <String>{for (final c in values) c.storageValue};
    for (final raw in usedCategories) {
      final normalized = normalizeStorage(raw);
      if (seenLower.add(normalized.toLowerCase())) {
        result.add(normalized);
      }
    }
    return result;
  }
}
