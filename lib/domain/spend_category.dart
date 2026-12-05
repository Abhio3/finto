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
}
