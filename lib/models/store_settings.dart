import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';

class StoreSettings {
  static StoreSettings? _instance;
  static StoreSettings get instance => _instance ??= StoreSettings._();
  StoreSettings._();

  String storeName = 'Tindahan ni Aling Nena';
  String storeAddress = 'Blk 5 Lot 3, Bagong Silangan, QC';
  String storePhone = '09171234567';
  bool autoPrintAfterSale = false;
  String? pairedPrinterAddress;
  String? pairedPrinterName;

  Future<void> load() async {
    final db = await DatabaseHelper.instance.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');
    final rows = await db.query('settings');
    final map = {for (final r in rows) r['key'] as String: r['value'] as String?};
    storeName = map['store_name'] ?? storeName;
    storeAddress = map['store_address'] ?? storeAddress;
    storePhone = map['store_phone'] ?? storePhone;
    autoPrintAfterSale = (map['auto_print'] ?? 'false') == 'true';
    pairedPrinterAddress = (map['printer_address']?.isEmpty ?? true) ? null : map['printer_address'];
    pairedPrinterName = (map['printer_name']?.isEmpty ?? true) ? null : map['printer_name'];
  }

  Future<void> save() async {
    final db = await DatabaseHelper.instance.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');
    final entries = <String, String>{
      'store_name': storeName,
      'store_address': storeAddress,
      'store_phone': storePhone,
      'auto_print': autoPrintAfterSale.toString(),
      'printer_address': pairedPrinterAddress ?? '',
      'printer_name': pairedPrinterName ?? '',
    };
    for (final e in entries.entries) {
      await db.insert('settings', {'key': e.key, 'value': e.value},
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }
}
