import 'package:flutter/foundation.dart';

/// Address of the computer running the simulator. Inside the Android emulator,
/// localhost is the emulator itself.
String get localHost =>
    defaultTargetPlatform == TargetPlatform.android ? '10.0.2.2' : 'localhost';
