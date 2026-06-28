import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'ble_service.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BleService()),
      ],
      child: const BleGestureApp(),
    ),
  );
}

class BleGestureApp extends StatelessWidget {
  const BleGestureApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BLE Gesture Auth',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bleService = context.watch<BleService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gesture Auth', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Icon(
              bleService.isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
              color: bleService.isConnected ? Colors.blueAccent : Colors.grey,
            ),
          )
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildConnectionStatus(bleService),
              const SizedBox(height: 40),
              _buildAuthCard(bleService.authStatus),
              const SizedBox(height: 30),
              _buildGestureInfo(bleService.lastGesture),
            ],
          ),
        ),
      ),
      floatingActionButton: bleService.isConnected || bleService.isScanning
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.read<BleService>().startScan(),
              icon: const Icon(Icons.search),
              label: const Text('Scan'),
            ),
    );
  }

  Widget _buildConnectionStatus(BleService service) {
    String text;
    Color color;

    if (service.isConnected) {
      text = "Connected to ESP32";
      color = Colors.greenAccent;
    } else if (service.isScanning) {
      text = "Scanning for devices...";
      color = Colors.orangeAccent;
    } else {
      text = "Disconnected";
      color = Colors.redAccent;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (service.isScanning && !service.isConnected)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(
              service.isConnected ? Icons.link : Icons.link_off,
              color: color,
              size: 20,
            ),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthCard(String status) {
    Color cardColor;
    String icon;

    switch (status) {
      case 'AUTHORIZED':
        cardColor = Colors.green;
        icon = '🔓';
        break;
      case 'ACCESS_DENIED':
        cardColor = Colors.red;
        icon = '🔒';
        break;
      case 'SPECIAL_ACTION':
        cardColor = Colors.amber;
        icon = '⚡';
        break;
      case 'UNKNOWN':
      default:
        cardColor = Colors.grey;
        icon = '❓';
        break;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: cardColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cardColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: cardColor.withOpacity(0.1),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            icon,
            style: const TextStyle(fontSize: 72),
          ),
          const SizedBox(height: 16),
          Text(
            status,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: cardColor,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGestureInfo(String gesture) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            "Last Gesture Detected",
            style: TextStyle(
              color: Colors.white54,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            gesture,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
