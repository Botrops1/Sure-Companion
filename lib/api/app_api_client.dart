import 'dart:io';

import 'package:http/io_client.dart';

import 'sure_api_client.dart';

/// The API client the real app uses, in the foreground (`main`) and in the
/// background check (issue #17). Connect timeout 5 s (plan 6.3); the client
/// sets the other timeouts itself.
SureApiClient createAppApiClient() => SureApiClient(
  httpClient: IOClient(
    HttpClient()..connectionTimeout = const Duration(seconds: 5),
  ),
);
