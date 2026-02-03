class Trolley {
  final String id;
  final String name;
  final bool isAvailable;

  Trolley({required this.id, required this.name, required this.isAvailable});

  factory Trolley.fromMap(String id, Map<String, dynamic> data) {
    return Trolley(
      id: id,
      name: data['name'] ?? '',
      isAvailable: data['isAvailable'] ?? false,
    );
  }
}
