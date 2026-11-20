import 'server_transport.dart';
import 'sure_api_client.dart';

/// The API client the real app uses, in the foreground (`main`) and in the
/// background check (issue #17). Connect timeout 5 s (plan 6.3); the client
/// sets the other timeouts itself. Each address trusts only its own
/// certificate when the user trusted one (plan 9.2).
SureApiClient createAppApiClient() =>
    SureApiClient(transport: IoServerTransport());
