/// A CSV file selected by the admin, carrying its name and decoded text.
class PickedCsv {
  const PickedCsv({required this.name, required this.content});

  final String name;
  final String content;
}
