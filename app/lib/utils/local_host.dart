import 'package:flutter/foundation.dart';

/// Address of the computer running the simulator. Inside the Android emulator,
/// localhost is the emulator itself.
String get localHost =>
    const String.fromEnvironment('DEV_HOST', defaultValue: '').isNotEmpty
    ? const String.fromEnvironment('DEV_HOST')
    : defaultTargetPlatform == TargetPlatform.android
    ? '10.0.2.2'
    : 'localhost';
