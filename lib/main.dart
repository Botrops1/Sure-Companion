import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/app_info.dart';
import 'security/safe_logger.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  installSafeErrorHandlers(SafeLogger.instance);
  SafeLogger.instance.log(LogEvent.appStart);
  runApp(SureCompanionApp(appInfo: loadAppInfo()));
}
