import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/io_client.dart';

import 'api/sure_api_client.dart';
import 'app/app.dart';
import 'app/app_info.dart';
import 'data/repo/connection_repository.dart';
import 'security/safe_logger.dart';
import 'security/secret_store.dart';
import 'state/connection_controller.dart';
import 'sync/connection_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  installSafeErrorHandlers(SafeLogger.instance);
  SafeLogger.instance.log(LogEvent.appStart);

  // Connect timeout 5 s (plan 6.3). The API client sets the other timeouts.
  final httpClient = IOClient(
    HttpClient()..connectionTimeout = const Duration(seconds: 5),
  );
  final connection = ConnectionController(
    ConnectionRepository(FlutterSecretStore()),
    ConnectionService(SureApiClient(httpClient: httpClient)),
  );

  // Starts reading the stored settings. The app shows a spinner until done.
  unawaited(connection.load());
  runApp(SureCompanionApp(appInfo: loadAppInfo(), connection: connection));
}
