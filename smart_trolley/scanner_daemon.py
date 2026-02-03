# smart_trolley/scanner_daemon.py
#
# Raspberry Pi Barcode Scanner Daemon
# Uses evdev to read directly from USB barcode scanner
# Scans product barcodes and updates the trolley's cart in Firestore

import sys
import os
import firebase_admin
from firebase_admin import credentials, firestore

# --- CONFIGURATION ---
TROLLEY_ID = "trolley01"  # Unique identifier for this trolley
STORE_ID = "store01"      # The store ID this trolley belongs to

# Path to your Firebase service account key
SERVICE_ACCOUNT_KEY_PATH = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), 
    "serviceAccountKey.json"
)

# --- EVDEV KEY MAPPING ---
KEY_MAP = {
    'KEY_1': '1', 'KEY_2': '2', 'KEY_3': '3', 'KEY_4': '4', 'KEY_5': '5',
    'KEY_6': '6', 'KEY_7': '7', 'KEY_8': '8', 'KEY_9': '9', 'KEY_0': '0',
    'KEY_A': 'A', 'KEY_B': 'B', 'KEY_C': 'C', 'KEY_D': 'D', 'KEY_E': 'E',
    'KEY_F': 'F', 'KEY_G': 'G', 'KEY_H': 'H', 'KEY_I': 'I', 'KEY_J': 'J',
    'KEY_K': 'K', 'KEY_L': 'L', 'KEY_M': 'M', 'KEY_N': 'N', 'KEY_O': 'O',
    'KEY_P': 'P', 'KEY_Q': 'Q', 'KEY_R': 'R', 'KEY_S': 'S', 'KEY_T': 'T',
    'KEY_U': 'U', 'KEY_V': 'V', 'KEY_W': 'W', 'KEY_X': 'X', 'KEY_Y': 'Y',
    'KEY_Z': 'Z', 'KEY_MINUS': '-', 'KEY_EQUAL': '=', 'KEY_SPACE': ' ',
    'KEY_DOT': '.', 'KEY_SLASH': '/', 'KEY_BACKSLASH': '\\',
}

def initialize_firebase():
    """Initializes the Firebase Admin SDK."""
    try:
        cred = credentials.Certificate(SERVICE_ACCOUNT_KEY_PATH)
        firebase_admin.initialize_app(cred)
        return firestore.client()
    except Exception as e:
        print(f"FATAL: Could not initialize Firebase. Error: {e}")
        sys.exit(1)

def find_barcode_scanner():
    """Find the USB barcode scanner device."""
    try:
        import evdev
    except ImportError:
        print("ERROR: evdev library not installed!")
        print("Run: sudo pip3 install evdev")
        sys.exit(1)
    
    devices = [evdev.InputDevice(path) for path in evdev.list_devices()]
    scanner_keywords = ['scanner', 'barcode', 'hid', 'reader', 'teleport', 'tp-2000', 'input']
    
    print("\n🔍 Searching for barcode scanner...")
    
    for device in devices:
        device_name_lower = device.name.lower()
        for keyword in scanner_keywords:
            if keyword in device_name_lower:
                print(f"   ✓ Found: {device.name}")
                print(f"   📍 Path: {device.path}")
                return device
    
    print("\n⚠️  Could not auto-detect scanner. Available devices:")
    for i, device in enumerate(devices):
        print(f"   [{i}] {device.path}: {device.name}")
    
    if devices:
        print("\n💡 TIP: Unplug the scanner, run the script, then plug it back in.")
        choice = input("\nEnter device number to use (or press Enter for last device): ").strip()
        if choice == "":
            return devices[-1]
        else:
            try:
                return devices[int(choice)]
            except (ValueError, IndexError):
                print("Invalid choice")
                sys.exit(1)
    
    print("No input devices found!")
    sys.exit(1)

def process_barcode(db, products_ref, cart_ref, product_id):
    """Process a scanned barcode and update the cart."""
    print(f"\n📦 [SCAN] Product ID: {product_id}")

    try:
        product_doc = products_ref.document(product_id).get()

        if not product_doc.exists:
            print(f"   ❌ Product '{product_id}' not found in store '{STORE_ID}'")
            return

        product_data = product_doc.to_dict()
        product_name = product_data.get('name', 'Unknown')
        product_price = product_data.get('price', 0)
        
        print(f"   ✓ Found: {product_name} (${product_price})")

        cart_item_ref = cart_ref.document(product_id)
        cart_item_doc = cart_item_ref.get()

        if cart_item_doc.exists:
            current_qty = cart_item_doc.to_dict().get('quantity', 1)
            print(f"   📈 Quantity: {current_qty} → {current_qty + 1}")
            cart_item_ref.update({"quantity": firestore.Increment(1)})
        else:
            print(f"   🆕 Adding to cart")
            cart_item_ref.set({
                "name": product_data.get("name"),
                "price": product_data.get("price"),
                "imageUrl": product_data.get("imageUrl", None),
                "quantity": 1,
            })
        
        print(f"   ✅ Cart updated!")

    except Exception as e:
        print(f"   ⚠️  ERROR: {e}")

def main():
    """Main function."""
    import evdev
    from evdev import ecodes
    
    db = initialize_firebase()
    products_ref = db.collection("stores").document(STORE_ID).collection("products")
    cart_ref = db.collection("trolleys").document(TROLLEY_ID).collection("cart")
    
    scanner = find_barcode_scanner()
    
    try:
        scanner.grab()
        print(f"\n🔒 Grabbed exclusive access to scanner")
    except Exception as e:
        print(f"⚠️  Could not grab exclusive access: {e}")
        print("   Try running with sudo")
    
    print("\n╔══════════════════════════════════════╗")
    print("║     SMART TROLLEY SCANNER DAEMON     ║")
    print("╠══════════════════════════════════════╣")
    print(f"║ Trolley ID: {TROLLEY_ID:<24} ║")
    print(f"║ Store ID:   {STORE_ID:<24} ║")
    print(f"║ Scanner:    {scanner.name[:24]:<24} ║")
    print("╚══════════════════════════════════════╝")
    print("\n🔍 Listening for barcode scans... (Ctrl+C to exit)\n")
    
    barcode_buffer = ""
    
    try:
        for event in scanner.read_loop():
            if event.type == ecodes.EV_KEY and event.value == 1:
                key_name = ecodes.KEY[event.code]
                
                if key_name == 'KEY_ENTER':
                    if barcode_buffer:
                        process_barcode(db, products_ref, cart_ref, barcode_buffer)
                        barcode_buffer = ""
                elif key_name in KEY_MAP:
                    barcode_buffer += KEY_MAP[key_name]
                    
    except KeyboardInterrupt:
        print("\n\n👋 Scanner daemon stopped.")
    finally:
        try:
            scanner.ungrab()
        except:
            pass

if __name__ == "__main__":
    main()
