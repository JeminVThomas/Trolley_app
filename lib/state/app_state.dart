import 'package:flutter/foundation.dart';
import 'package:myapp/data/store.dart';
import 'package:myapp/data/trolley.dart';

class AppState with ChangeNotifier {
  Store? _selectedStore;
  Trolley? _selectedTrolley;

  Store? get selectedStore => _selectedStore;
  Trolley? get selectedTrolley => _selectedTrolley;

  String? get selectedStoreId => _selectedStore?.id;

  void setStore(Store store) {
    _selectedStore = store;
    _selectedTrolley = null; // Reset trolley when store changes
    notifyListeners();
  }

  void setTrolley(Trolley trolley) {
    _selectedTrolley = trolley;
    notifyListeners();
  }
}
