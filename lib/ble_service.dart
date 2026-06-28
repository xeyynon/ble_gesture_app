import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BleService extends ChangeNotifier {
  static const String SERVICE_UUID = "12345678-1234-1234-1234-123456789abc";
  static const String AUTH_CHAR_UUID = "12345678-1234-1234-1234-123456789ab1";
  static const String GESTURE_CHAR_UUID = "12345678-1234-1234-1234-123456789ab2";

  BluetoothDevice? _device;
  BluetoothCharacteristic? _authChar;
  BluetoothCharacteristic? _gestureChar;

  String _authStatus = "UNKNOWN";
  String _lastGesture = "None";
  bool _isConnected = false;
  bool _isScanning = false;

  String get authStatus => _authStatus;
  String get lastGesture => _lastGesture;
  bool get isConnected => _isConnected;
  bool get isScanning => _isScanning;

  StreamSubscription? _scanSubscription;
  StreamSubscription? _connectionSubscription;

  BleService() {
    FlutterBluePlus.adapterState.listen((state) {
      if (state == BluetoothAdapterState.on) {
        // Start scanning automatically if not connected
        if (!_isConnected) {
          startScan();
        }
      }
    });
  }

  void startScan() async {
    if (_isScanning) return;
    _isScanning = true;
    notifyListeners();

    try {
      await FlutterBluePlus.startScan(
          withServices: [Guid(SERVICE_UUID)], timeout: const Duration(seconds: 15));

      _scanSubscription = FlutterBluePlus.onScanResults.listen((results) {
        if (results.isNotEmpty) {
          ScanResult result = results.first;
          stopScan();
          _connectToDevice(result.device);
        }
      });
    } catch (e) {
      if (kDebugMode) print("Error scanning: $e");
      _isScanning = false;
      notifyListeners();
    }
  }

  void stopScan() async {
    await FlutterBluePlus.stopScan();
    _scanSubscription?.cancel();
    _isScanning = false;
    notifyListeners();
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    _device = device;
    try {
      await device.connect();
      _isConnected = true;
      notifyListeners();

      _connectionSubscription = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _isConnected = false;
          _device = null;
          _authStatus = "UNKNOWN";
          _lastGesture = "None";
          notifyListeners();
          startScan(); // Try to reconnect
        }
      });

      await _discoverServices();
    } catch (e) {
      if (kDebugMode) print("Connection error: $e");
      _isConnected = false;
      notifyListeners();
    }
  }

  Future<void> _discoverServices() async {
    if (_device == null) return;

    List<BluetoothService> services = await _device!.discoverServices();
    for (BluetoothService service in services) {
      if (service.uuid.toString() == SERVICE_UUID) {
        for (BluetoothCharacteristic char in service.characteristics) {
          if (char.uuid.toString() == AUTH_CHAR_UUID) {
            _authChar = char;
            await _authChar!.setNotifyValue(true);
            _authChar!.onValueReceived.listen((value) {
              _authStatus = utf8.decode(value);
              notifyListeners();
            });
          } else if (char.uuid.toString() == GESTURE_CHAR_UUID) {
            _gestureChar = char;
            await _gestureChar!.setNotifyValue(true);
            _gestureChar!.onValueReceived.listen((value) {
              _lastGesture = utf8.decode(value).trim();
              
              String upperGesture = _lastGesture.toUpperCase();
              if (upperGesture.contains('DOUBLE TAP') || upperGesture.contains('DOUBLE_TAP')) {
                _authStatus = 'AUTHORIZED';
              } else if (upperGesture.contains('LONG PRESS') || upperGesture.contains('LONG_PRESS')) {
                _authStatus = 'ACCESS_DENIED';
              } else if (upperGesture.contains('TAP HOLD TAP') || upperGesture.contains('TAP_HOLD_TAP')) {
                _authStatus = 'SPECIAL_ACTION';
              } else {
                _authStatus = 'UNKNOWN';
              }
              
              notifyListeners();
            });
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _connectionSubscription?.cancel();
    _device?.disconnect();
    super.dispose();
  }
}
