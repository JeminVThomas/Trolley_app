class Store {
  final String id;
  final String name;

  Store({required this.id, required this.name});

  factory Store.fromMap(String id, Map<String, dynamic> data) {
    return Store(
      id: id,
      name: data['name'] ?? '',
    );
  }
}
