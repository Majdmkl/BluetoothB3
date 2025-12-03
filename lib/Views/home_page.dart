import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../ViewModels/home_view_model.dart';
import '../Model/polar_repository.dart';
import '../Model/polar_device.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  PolarDevice? _selectedDevice;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Polar Verity Sense – Bluetooth test'),
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          // Permissions-rad
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _requestBluetoothPermissions,
                    child: const Text('1. Allow Bluetooth & Location'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Scan-knappar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: vm.isScanning
                        ? null
                        : () {
                            vm.startScan();
                          },
                    child: const Text('2. Start scan'),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed:
                      vm.isScanning ? () => vm.stopScan() : null,
                  child: const Text('Stop scan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Connection state
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                const Text(
                  'Connection:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Text(vm.connectionState.name),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Lista med Polar-enheter
          Expanded(
            child: _buildDeviceList(vm),
          ),
          // Logs
          SizedBox(
            height: 200,
            child: _buildLogList(vm),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceList(HomeViewModel vm) {
    if (vm.devices.isEmpty) {
      return const Center(
        child: Text('No Polar devices found yet.'),
      );
    }

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(8.0),
          child: Text(
            '3. Select device and connect',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: vm.devices.length,
            itemBuilder: (context, index) {
              final device = vm.devices[index];
              final isSelected =
                  _selectedDevice?.deviceId == device.deviceId;
              return ListTile(
                title: Text(device.name),
                subtitle: Text(
                    'ID: ${device.deviceId}, RSSI: ${device.rssi}'),
                selected: isSelected,
                onTap: () {
                  setState(() {
                    _selectedDevice = device;
                  });
                },
                trailing: isSelected
                    ? ElevatedButton(
                        onPressed: () => vm.connect(device),
                        child: const Text('Connect'),
                      )
                    : null,
              );
            },
          ),
        ),
        if (_selectedDevice != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: ElevatedButton(
              onPressed: () => vm.disconnect(),
              child: const Text('Disconnect'),
            ),
          ),
      ],
    );
  }

  Widget _buildLogList(HomeViewModel vm) {
    return Column(
      children: [
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
          child: Row(
            children: [
              const Text(
                'Logs (for debugging ACC / BLE):',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => vm.clearLogs(),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            reverse: true,
            itemCount: vm.logs.length,
            itemBuilder: (context, index) {
              final log = vm.logs[vm.logs.length - 1 - index];
              return ListTile(
                dense: true,
                title: Text(log.text),
                subtitle:
                    Text(log.timestamp.toLocal().toIso8601String()),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Ber om de rättigheter som behövs för Polar SDK på Android.
  Future<void> _requestBluetoothPermissions() async {
    if (!Platform.isAndroid) {
      // iOS har annan permission-hantering; kan ignoreras i kursen om ni bara kör Android.
      return;
    }

    final List<Permission> permissions = [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ];

    final status = await permissions.request();

    final denied = status.entries
        .where((e) => e.value.isDenied || e.value.isPermanentlyDenied)
        .toList();

    if (denied.isNotEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Bluetooth permissions denied. Cannot scan for devices.'),
          ),
        );
      }
    }
  }
}
