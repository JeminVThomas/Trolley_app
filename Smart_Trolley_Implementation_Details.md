# Smart Trolley App - Implementation Details & Results

This document provides a comprehensive module-wise implementation breakdown of the **Smart Trolley** application, including technologies used, code snippets, and system architecture.

---

## 1. System Architecture Overview

```mermaid
graph TB
    subgraph "Customer Mobile App (Flutter)"
        A[Login/Registration] --> B[Store Selection]
        B --> C[Trolley Selection]
        C --> D[Live Cart View]
    end
    
    subgraph "Admin Panel (Flutter)"
        E[Admin Login] --> F[Dashboard]
        F --> G[Product Management]
        F --> H[Payment Verification]
        F --> I[Trolley Monitoring]
    end
    
    subgraph "Hardware Layer"
        J[Raspberry Pi] --> K[USB Barcode Scanner]
        K --> L[evdev Driver]
        L --> M[Scanner Daemon Python]
    end
    
    subgraph "Backend (Firebase)"
        N[(Firestore Database)]
        O[Firebase Auth]
        P[Custom Claims]
    end
    
    D <--> N
    M --> N
    A --> O
    E --> O
    F --> P
```

---

## 2. Technology Stack

| Component | Technology | Version/Notes |
|-----------|-----------|---------------|
| **Mobile Framework** | Flutter | SDK ^3.4.0, Material 3 Design |
| **State Management** | Provider | `ChangeNotifierProvider` pattern |
| **Navigation** | go_router | Declarative routing with auth guards |
| **Backend** | Firebase | Firestore, Authentication |
| **QR Scanner** | mobile_scanner | Camera-based barcode reading |
| **Typography** | Google Fonts | Oswald, Roboto, Open Sans |
| **Hardware Scanner** | Python + evdev | Raspberry Pi USB scanner daemon |

---

## 3. Module-wise Implementation

### 3.1 Authentication Module

**Files:** [auth_service.dart](file:///c:/Users/jemin/Downloads/product_scanner_app/lib/auth/auth_service.dart)

The authentication system uses **Firebase Authentication** with email/password credentials and custom claims for role-based access control.

#### Key Code Snippet

```dart
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get user claims (for admin role verification)
  Future<Map<String, dynamic>?> getUserClaims() async {
    final user = _auth.currentUser;
    if (user != null) {
      final idTokenResult = await user.getIdTokenResult(true);
      return idTokenResult.claims;
    }
    return null;
  }

  // Sign in with email and password
  Future<UserCredential?> signInWithEmailAndPassword(
      String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
        email: email, password: password);
  }
}
```

#### Admin Claims Setup

Admin users are configured via a Node.js script that sets Firebase Custom Claims:

```javascript
// admin_scripts/set_admin_claims.js
admin.auth().setCustomUserClaims(user.uid, { 
  admin: true, 
  storeId: storeId 
});
```

**Usage:** `node set_admin_claims.js admin@store.com store01`

---

### 3.2 Data Models

**Files:** [product.dart](file:///c:/Users/jemin/Downloads/product_scanner_app/lib/data/product.dart), [cart_item.dart](file:///c:/Users/jemin/Downloads/product_scanner_app/lib/data/cart_item.dart)

#### Product Model

```dart
class Product {
  final String id;       // Barcode/Product ID
  final String name;
  final double price;
  final String sectionCode;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.sectionCode,
  });

  factory Product.fromMap(Map<String, dynamic> map, String id) {
    return Product(
      id: id,
      name: map['name'] ?? '',
      price: map['price']?.toDouble() ?? 0.0,
      sectionCode: map['sectionCode'] ?? '',
    );
  }
}
```

#### Firestore Database Structure

```
stores/
├── {storeId}/
│   ├── name: "Store Name"
│   ├── products/
│   │   └── {productId}/
│   │       ├── name: "Product Name"
│   │       ├── price: 9.99
│   │       └── sectionCode: "A1"
│   └── trolleys/
│       └── {trolleyId}/
│           ├── name: "Trolley 01"
│           └── isAvailable: true

trolleys/
└── {trolleyId}/
    └── cart/
        └── {productId}/
            ├── name: "Product Name"
            ├── price: 9.99
            ├── quantity: 2
            └── imageUrl: "..."
```

---

### 3.3 Real-time Cart Synchronization

**Files:** [cart_service.dart](file:///c:/Users/jemin/Downloads/product_scanner_app/lib/features/cart/cart_service.dart)

The `CartService` provides **real-time synchronization** between the Raspberry Pi scanner and the Flutter app using Firestore snapshots.

```dart
class CartService with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _trolleyId;
  List<CartItem> _items = [];

  /// Listen to the cart collection for the current trolley
  void _listenToCart() {
    if (_trolleyId == null) return;

    _firestore
        .collection('trolleys')
        .doc(_trolleyId)
        .collection('cart')
        .snapshots()
        .listen((snapshot) {
      _items = snapshot.docs
          .map((doc) => CartItem.fromMap(doc.id, doc.data()))
          .toList();
      _isLoading = false;
      notifyListeners();
    });
  }

  /// Calculate total price of all items
  double get total =>
      _items.fold(0.0, (total, item) => total + item.totalPrice);
}
```

> [!TIP]
> The real-time sync enables the mobile app to instantly display products as they are scanned by the Raspberry Pi hardware.

---

### 3.4 Raspberry Pi Scanner Daemon

**Files:** [scanner_daemon.py](file:///c:/Users/jemin/Downloads/product_scanner_app/smart_trolley/scanner_daemon.py)

The **Python daemon** runs on a Raspberry Pi with a USB barcode scanner, using the `evdev` library to capture raw input events.

#### Scanner Workflow

```mermaid
sequenceDiagram
    participant Scanner as USB Barcode Scanner
    participant Daemon as Python Daemon
    participant Firestore as Cloud Firestore
    participant App as Flutter App
    
    Scanner->>Daemon: Barcode scanned (key events)
    Daemon->>Daemon: Build barcode from KEY events
    Daemon->>Firestore: Query stores/{storeId}/products/{barcode}
    Firestore-->>Daemon: Product data
    alt Product exists
        Daemon->>Firestore: Update trolleys/{trolleyId}/cart/{barcode}
        Firestore-->>App: Real-time snapshot update
        App->>App: Update UI with new item
    else Product not found
        Daemon->>Daemon: Log error
    end
```

#### Key Code Snippet

```python
def process_barcode(db, products_ref, cart_ref, product_id):
    """Process a scanned barcode and update the cart."""
    print(f"\n📦 [SCAN] Product ID: {product_id}")

    product_doc = products_ref.document(product_id).get()

    if not product_doc.exists:
        print(f"   ❌ Product '{product_id}' not found")
        return

    product_data = product_doc.to_dict()
    print(f"   ✓ Found: {product_data.get('name')}")

    cart_item_ref = cart_ref.document(product_id)
    cart_item_doc = cart_item_ref.get()

    if cart_item_doc.exists:
        # Increment quantity
        cart_item_ref.update({"quantity": firestore.Increment(1)})
    else:
        # Add new item
        cart_item_ref.set({
            "name": product_data.get("name"),
            "price": product_data.get("price"),
            "quantity": 1,
        })
```

#### Scanner Event Loop

```python
# Reading barcode from USB scanner using evdev
for event in scanner.read_loop():
    if event.type == ecodes.EV_KEY and event.value == 1:
        key_name = ecodes.KEY[event.code]
        
        if key_name == 'KEY_ENTER':
            # Barcode complete - process it
            process_barcode(db, products_ref, cart_ref, barcode_buffer)
            barcode_buffer = ""
        elif key_name in KEY_MAP:
            barcode_buffer += KEY_MAP[key_name]
```

---

### 3.5 Navigation & Routing

**Files:** [app_router.dart](file:///c:/Users/jemin/Downloads/product_scanner_app/lib/navigation/app_router.dart)

The app uses **go_router** for declarative routing with authentication guards.

#### Route Structure

| Path | Screen | Access |
|------|--------|--------|
| `/` | Login | Public |
| `/register` | Registration | Public |
| `/store-selection` | Store Selection | Authenticated |
| `/home` | Home/Cart View | Authenticated |
| `/cart` | Full Cart Screen | Authenticated |
| `/qr_scanner` | QR Scanner | Authenticated |
| `/admin/login` | Admin Login | Admin Only |
| `/admin/home` | Admin Dashboard | Admin Only |
| `/admin/home/products` | Product Management | Admin Only |
| `/admin/home/payments` | Payment Verification | Admin Only |

#### Auth Guard Implementation

```dart
redirect: (BuildContext context, GoRouterState state) async {
  final bool loggedIn = _authService.currentUser != null;
  final bool inAdminSection = state.matchedLocation.startsWith('/admin');

  if (inAdminSection && loggedIn && state.matchedLocation != '/admin/login') {
    final user = _authService.currentUser!;
    final idTokenResult = await user.getIdTokenResult(true);
    if (idTokenResult.claims?['admin'] != true) {
      return '/'; // Redirect non-admins away
    }
  }
  return null;
}
```

---

### 3.6 Admin Panel

**Files:** [admin_home_screen.dart](file:///c:/Users/jemin/Downloads/product_scanner_app/lib/admin/home/admin_home_screen.dart), [product_management_screen.dart](file:///c:/Users/jemin/Downloads/product_scanner_app/lib/admin/products/product_management_screen.dart)

#### Features
- **Product Management**: Add, edit, delete products with barcode IDs
- **Live Trolley Monitoring**: Real-time view of trolley statuses
- **Payment Verification**: Process customer checkouts

#### Product Management Code

```dart
void _showProductDialog(BuildContext context, {required String storeId}) {
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text('Add Product'),
        content: Column(
          children: [
            TextField(
              controller: productIdController,
              decoration: InputDecoration(
                labelText: 'Product ID (Barcode)',
                helperText: 'Enter the barcode number',
              ),
            ),
            TextField(controller: nameController, ...),
            TextField(controller: priceController, ...),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              ProductService().addProduct(storeId, Product(
                id: productIdController.text,
                name: nameController.text,
                price: double.parse(priceController.text),
              ));
            },
            child: Text('Save'),
          ),
        ],
      );
    },
  );
}
```

---

### 3.7 Home Screen & Live Cart

**Files:** [home_screen.dart](file:///c:/Users/jemin/Downloads/product_scanner_app/lib/features/home/home_screen.dart)

The home screen displays:
1. **Trolley Selection** - QR scan or list selection
2. **Live Cart Items** - Real-time product list with quantities
3. **Total Calculation** - Running total of cart items

#### Live Cart UI Builder

```dart
Widget _buildLiveCart(BuildContext context, CartService cartService) {
  return Column(
    children: [
      // Trolley info header
      Container(
        padding: const EdgeInsets.all(16),
        child: Text('Trolley: ${appState.selectedTrolley!.name}'),
      ),
      
      // Live cart items list
      Expanded(
        child: ListView.builder(
          itemCount: cartService.items.length,
          itemBuilder: (context, index) {
            final item = cartService.items[index];
            return ListTile(
              title: Text(item.name),
              subtitle: Text('\$${item.price.toStringAsFixed(2)}'),
              trailing: Text('x${item.quantity}'),
            );
          },
        ),
      ),
      
      // Total bar
      Container(
        child: Text('Total: \$${cartService.total.toStringAsFixed(2)}'),
      ),
    ],
  );
}
```

---

## 4. Provider State Management

**Files:** [main.dart](file:///c:/Users/jemin/Downloads/product_scanner_app/lib/main.dart)

All services are injected via `MultiProvider` at the app root:

```dart
return MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => ThemeProvider()),
    Provider<AuthService>(create: (_) => AuthService()),
    ChangeNotifierProvider(create: (_) => CartService()),
    Provider<ProductService>(create: (_) => ProductService()),
    ChangeNotifierProvider(create: (_) => AppState()),
  ],
  child: const MainApp(),
);
```

---

## 5. Material 3 Theming

The app uses Material 3 with `ColorScheme.fromSeed`:

```dart
final ThemeData lightTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Colors.deepPurple,
    brightness: Brightness.light,
  ),
  textTheme: TextTheme(
    displayLarge: GoogleFonts.oswald(fontSize: 57, fontWeight: FontWeight.bold),
    titleLarge: GoogleFonts.roboto(fontSize: 22, fontWeight: FontWeight.w500),
    bodyMedium: GoogleFonts.openSans(fontSize: 14),
  ),
);
```

---

## 6. Summary

| Feature | Implementation Status |
|---------|----------------------|
| User Authentication | ✅ Firebase Auth |
| Store Selection | ✅ Firestore + QR Scanner |
| Trolley Selection | ✅ QR Code & List View |
| Product Scanning (Pi) | ✅ evdev + Firebase Admin SDK |
| Real-time Cart Sync | ✅ Firestore Snapshots |
| Admin Product CRUD | ✅ Full Management |
| Role-based Access | ✅ Custom Claims |
| Dark/Light Theme | ✅ Provider-based |

