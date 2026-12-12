import 'package:finance_app/features/security/data/device_authenticator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// HTTP client that always fails, as if offline.
http.Client offlineHttpClient() =>
    MockClient((request) async => http.Response('offline', 503));

class FakeAuthenticator implements DeviceAuthenticator {
  new({this.supported = true, this.succeed = true});

  bool supported;
  bool succeed;
  int calls = 0;

  @override
  bool isAuthenticating = false;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> authenticate(String reason) async {
    calls++;
    return succeed;
  }
}
