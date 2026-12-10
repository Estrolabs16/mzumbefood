import 'package:flutter_contacts/flutter_contacts.dart';

class ContactService {
  static Future<bool> _ensurePermission() async {
    final status = await FlutterContacts.permissions.request(PermissionType.readWrite);
    return status.name == 'granted' || status.name == 'limited';
  }

  static Future<List<Contact>> getContacts() async {
    final granted = await _ensurePermission();
    if (!granted) return [];
    return FlutterContacts.getAll(
      properties: const {
        ContactProperty.name,
        ContactProperty.phone,
      },
    );
  }

  static Future<void> saveCustomerContact({
    required String name,
    required String phone,
  }) async {
    final granted = await _ensurePermission();
    if (!granted) throw Exception('Contacts permission denied');
    await FlutterContacts.create(Contact(
      name: Name(first: name),
      phones: [Phone(number: phone)],
    ));
  }
}
