import 'dart:io';
import 'package:flutter/foundation.dart';

import 'mobile_vpn_engine.dart';
import 'vpn_engine_adapter.dart';
import 'windows_vpn_engine.dart';

VpnEngineAdapter createPlatformVpnEngine({
  required StageCallback onStageChanged,
  required StatusCallback onStatusChanged,
  required LogCallback onLog,
}) {
  if (!kIsWeb && Platform.isWindows) {
    return WindowsVpnEngine(
      onStageChanged: onStageChanged,
      onStatusChanged: onStatusChanged,
      onLog: onLog,
    );
  }
  return MobileVpnEngine(
    onStageChanged: onStageChanged,
    onStatusChanged: onStatusChanged,
    onLog: onLog,
  );
}
