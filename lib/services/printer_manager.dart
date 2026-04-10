import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import '../models/store_settings.dart';

class PrinterManager {
  static final PrinterManager instance = PrinterManager._();
  PrinterManager._();

  final _plugin = BlueThermalPrinter.instance;

  Future<List<BluetoothDevice>> getAvailableDevices() async {
    try {
      return await _plugin.getBondedDevices();
    } catch (_) {
      return [];
    }
  }

  Future<bool> connect(BluetoothDevice device) async {
    try {
      await _plugin.connect(device);
      final settings = StoreSettings.instance;
      settings.pairedPrinterAddress = device.address;
      settings.pairedPrinterName = device.name;
      await settings.save();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await _plugin.disconnect();
    } catch (_) {}
  }

  Future<bool> get isConnected async {
    try {
      return await _plugin.isConnected ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> printBytes(Uint8List bytes) async {
    try {
      final connected = await isConnected;
      if (!connected) {
        // Try to reconnect to last paired printer
        final settings = StoreSettings.instance;
        if (settings.pairedPrinterAddress != null) {
          final devices = await getAvailableDevices();
          final target = devices.where(
            (d) => d.address == settings.pairedPrinterAddress).firstOrNull;
          if (target != null) {
            final ok = await connect(target);
            if (!ok) return false;
          } else {
            return false;
          }
        } else {
          return false;
        }
      }
      await _plugin.writeBytes(bytes);
      return true;
    } catch (_) {
      return false;
    }
  }
}

class PrinterSelectionSheet extends StatefulWidget {
  const PrinterSelectionSheet({super.key});

  @override
  State<PrinterSelectionSheet> createState() => _PrinterSelectionSheetState();
}

class _PrinterSelectionSheetState extends State<PrinterSelectionSheet> {
  List<BluetoothDevice> _devices = [];
  bool _loading = true;
  String? _connectingAddress;

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    setState(() => _loading = true);
    _devices = await PrinterManager.instance.getAvailableDevices();
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final paired = StoreSettings.instance.pairedPrinterAddress;
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          width: 40, height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFF333333), borderRadius: BorderRadius.circular(2)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            const Text('🖨️', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Text('Select Bluetooth Printer',
                style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            TextButton.icon(
              onPressed: _scan,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Scan'),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          )
        else if (_devices.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(children: [
              const Text('📡', style: TextStyle(fontSize: 40)),
              const SizedBox(height: 12),
              Text('No paired Bluetooth devices found.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('Pair your thermal printer in Android Bluetooth settings first.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center),
            ]),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: _devices.length,
            itemBuilder: (ctx, i) {
              final device = _devices[i];
              final isCurrent = device.address == paired;
              final isConnecting = _connectingAddress == device.address;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? const Color(0xFF2DC653).withOpacity(0.1)
                      : const Color(0xFF252525),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isCurrent
                        ? const Color(0xFF2DC653).withOpacity(0.4)
                        : const Color(0xFF333333),
                  ),
                ),
                child: ListTile(
                  leading: Icon(
                    Icons.print_rounded,
                    color: isCurrent
                        ? const Color(0xFF2DC653)
                        : const Color(0xFF9E9E9E),
                  ),
                  title: Text(device.name ?? 'Unknown Device',
                      style: Theme.of(context).textTheme.titleMedium),
                  subtitle: Text(device.address ?? '',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontSize: 11)),
                  trailing: isConnecting
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : isCurrent
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2DC653).withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text('Connected',
                                  style: TextStyle(
                                    color: Color(0xFF2DC653),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  )),
                            )
                          : const Icon(Icons.chevron_right_rounded,
                              color: Color(0xFF9E9E9E)),
                  onTap: isCurrent ? null : () async {
                    setState(() => _connectingAddress = device.address);
                    final ok = await PrinterManager.instance.connect(device);
                    if (!mounted) return;
                    setState(() => _connectingAddress = null);
                    if (ok) {
                      Navigator.pop(context, device);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Could not connect to printer'),
                        backgroundColor: Color(0xFFE63946),
                      ));
                    }
                  },
                ),
              );
            },
          ),
        const SizedBox(height: 8),
      ]),
    );
  }
}
