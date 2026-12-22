import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/features/notifications/repositories/notifications_repository.dart';
import 'package:setcraft/features/notifications/services/notification_service.dart';

class _Repository extends NotificationsRepository {
  final saved = <Map<String, dynamic>>[];
  bool offline = false;

  @override
  Future<Map<String, dynamic>> preferences() async => {'deliveryReady': true};

  @override
  Future<Map<String, dynamic>> save(Map<String, dynamic> changes,
      {String? ownerToken}) async {
    if (offline) throw StateError('offline');
    saved.add(changes);
    return changes;
  }
}

class _Service extends NotificationService {
  final _Repository data;
  int registrations = 0, refreshes = 0;
  bool refuse = true, permission = true;
  _Service(this.data) : super(repository: data) {
    configured = true;
  }

  @override
  Future<void> initialize() async {}
  @override
  Future<void> refresh() async => refreshes++;
  @override
  Future<bool> requestPermission() async => permission;
  @override
  Future<String> timezone() async => 'Asia/Kolkata';
  @override
  Future<void> registerPhone() async {
    registrations++;
    if (refuse) throw Exception('FCM Registration failed!');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    String part(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    FlutterSecureStorage.setMockInitialValues({
      'fitai_access_token': '${part({})}.${part({'userId': 'member'})}.x',
      'fitai_user_id': 'member'
    });
  });

  testWidgets('A refused push token keeps reminders on and retries',
      (tester) async {
    final service = _Service(_Repository());
    final result = await service.enable();
    expect(result['enabled'], isTrue);
    expect(service.data.saved.single,
        {'enabled': true, 'timezone': 'Asia/Kolkata'});
    expect(service.registrations, 1);
    expect(service.refreshes, 0);
    await tester.pump(const Duration(seconds: 6));
    expect(service.refreshes, 1);
  });

  testWidgets('A connected phone does not retry', (tester) async {
    final service = _Service(_Repository())..refuse = false;
    await service.enable();
    await tester.pump(const Duration(minutes: 1));
    expect(service.refreshes, 0);
  });

  testWidgets('Denied permission and a failed save are still reported',
      (tester) async {
    final denied = _Service(_Repository())..permission = false;
    await expectLater(denied.enable(), throwsStateError);
    expect(denied.data.saved, isEmpty);
    final offline = _Service(_Repository()..offline = true);
    await expectLater(offline.enable(), throwsStateError);
    expect(offline.registrations, 0);
  });
}
