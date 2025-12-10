// lib/Views/home_page.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../ViewModels/home_view_model.dart';
import '../ViewModels/measurement_view_model.dart';
import '../Model/polar_repository.dart';
import 'measurement_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Future<void> _requestPermissions() async {
    if (Platform.isIOS) {
      await [
        Permission.bluetooth,
        Permission.locationWhenInUse,
      ].request();
    } else {
      await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final measurementVm = context.watch<MeasurementViewModel>();

    final isConnected =
        vm.connectionState == PolarConnectionState.connected;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Polar Verity Sense – Bluetooth test',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // --- Steg 1: tillstånd för BT + location ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _requestPermissions,
                  child: const Text('1. Allow Bluetooth & Location'),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // --- Steg 2: scan / stop scan ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: vm.isScanning ? null : vm.startScan,
                      child: const Text('2. Start scan'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: vm.isScanning ? vm.stopScan : null,
                      child: const Text('Stop scan'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // --- Connection status ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  const Text(
                    'Connection: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(vm.connectionState.name),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // --- Lista med hittade Polar-enheter ---
            if (vm.devices.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Found Polar devices:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 80,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: vm.devices.length,
                        itemBuilder: (context, index) {
                          final d = vm.devices[index];
                          return Padding(
                            padding:
                                const EdgeInsets.only(right: 8.0),
                            child: OutlinedButton(
                              onPressed: () =>
                                  vm.connect(d), // anslut till vald
                              child: Text(
                                d.name ?? d.deviceId,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Text('No Polar devices found yet.'),
              ),

            const SizedBox(height: 16),

            // --- BACKGROUND RECORDING-indikator ---
            if (measurementVm.isRecording)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Card(
                  color: Colors.orange.shade50,
                  child: ListTile(
                    leading: const Icon(
                      Icons.fiber_manual_record,
                      color: Colors.red,
                    ),
                    title: const Text('Recording in background'),
                    subtitle: Text(
                      measurementVm.usePolar
                          ? 'Using Polar sensor'
                          : 'Using phone sensors',
                    ),
                    trailing: TextButton(
                      onPressed: measurementVm.stop,
                      child: const Text('Stop'),
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MeasurementPage(
                            usePolar: measurementVm.usePolar,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // --- Start measurement-knappar ---
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Start measurement',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MeasurementPage(
                              usePolar: false,
                            ),
                          ),
                        );
                      },
                      child: Text(
                        measurementVm.isRecording &&
                                !measurementVm.usePolar
                            ? 'View recording – phone sensors'
                            : 'Start recording – phone sensors',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isConnected
                          ? () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const MeasurementPage(
                                    usePolar: true,
                                  ),
                                ),
                              );
                            }
                          : null,
                      child: Text(
                        measurementVm.isRecording &&
                                measurementVm.usePolar
                            ? 'View recording – Polar sensor'
                            : 'Start recording – Polar sensor',
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // --- Logs ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  const Text(
                    'Logs (for debugging ACC / BLE):',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: vm.clearLogs,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),

            // Logslista fyller resten av skärmen
            Expanded(
              child: ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0),
                itemCount: vm.logs.length,
                itemBuilder: (context, index) {
                  final log = vm.logs[index];
                  return Text(log.text);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
