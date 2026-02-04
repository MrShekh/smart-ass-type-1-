import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

class ContactService {
  // Hardcoded aliases for special people
  // You can fill this with numbers: {'maa': '98765....', 'papa': '91234...'}
  final Map<String, String> _aliases = {
     'maa': '7874664077',
     'papa': '9824378122',
  };

  Future<String?> getPhoneNumber(String name) async {
    final query = name.toLowerCase().trim();
    
    // 1. Check Aliases first
    if (_aliases.containsKey(query)) {
      return _aliases[query];
    }

    if (await Permission.contacts.request().isGranted) {
      try {
        List<Contact> contacts = await FlutterContacts.getContacts(withProperties: true);
        
        // 2. Exact Match (Best)
        var contact = contacts.firstWhere(
          (c) => c.displayName.toLowerCase() == query,
          orElse: () => Contact(),
        );
        
        // 3. Starts With (Better)
        if (contact.id.isEmpty) {
           contact = contacts.firstWhere(
            (c) => c.displayName.toLowerCase().startsWith(query),
            orElse: () => Contact(),
          );
        }

        // 4. Contains (Fallback)
        if (contact.id.isEmpty) {
          contact = contacts.firstWhere(
            (c) => c.displayName.toLowerCase().contains(query),
            orElse: () => Contact(),
          );
        }

        if (contact.phones.isNotEmpty) {
           String phone = contact.phones.first.number;
           // Clean number
           phone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
           return phone;
        }
      } catch (e) {
        print("Contact Lookup Error: $e");
      }
    }
    return null;
  }
}
