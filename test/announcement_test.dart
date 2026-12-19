import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:nhtk_schedule/storage/db.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhtk_schedule/notifications/announcement_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Публикация, повторная проверка, снятие и офлайн-кеш', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDb.inMemory();
    addTearDown(db.close);
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    String stamp(int offset) =>
        DateTime.fromMillisecondsSinceEpoch(now+offset,isUtc:true).toIso8601String();
    Map<String, String> item(String id, int start, int end) => {
        'id': id, 'title': 'Новость', 'body': 'Обновление 🔔',
        'startsAt': stamp(start), 'expiresAt': stamp(end),
    };
    final post = item('android-1', -60000, 3600000);
    var content = jsonEncode({'schemaVersion':1,'announcements':[
        post, item('expired',-60000,-1000), item('future',600000,7200000)
    ]});
    final dio = Dio();
    final requests = <String>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest:(options,handler) {
      requests.add(options.uri.toString());
      handler.resolve(Response<String>(
        requestOptions:options, data:content, statusCode:200,
        headers: Headers.fromMap({'content-type':['text/plain; charset=utf-8']}),
      ));
    }));
    final sent = <String>[];
    final service = AnnouncementService(db,dio:dio,show:(id,title,body) async {
      sent.add(body);
    });
    final first = await service.refresh();
    expect(first.single.id, 'android-1');
    expect(requests, [announcementSourceUrl]);
    await Future.wait([service.notifyNew(first),service.notifyNew(first)]);
    await service.notifyNew(await service.refresh());
    expect(sent, ['Обновление 🔔']);
    expect(requests.length,1);
    content = '<html>offline</html>';
    expect((await service.refresh(force:true)).single.id,'android-1');
    expect(requests[1],announcementApiUrl);
    await service.dismiss('android-1');
    expect(await service.refresh(),isEmpty);
    content = jsonEncode({'schemaVersion':1,'announcements':[item('android-2',-60000,3600000)]});
    final next = await service.refresh(force:true);
    expect(next.single.id, 'android-2');
    await service.notifyNew(next);
    expect(sent.length,2);
    content = '{"schemaVersion":1,"announcements":[]}';
    expect(await service.refresh(force:true),isEmpty);
    expect(await service.refresh(),isEmpty);
  });

  test('Публикация администратора и защита от повторяющихся записей', () {
    final post = {
      'id': '97ef42ec02d049bd8d11c716e7a7c2ce',
      'title': 'Обновление',
      'body': 'Новая версия\nуже доступна',
      'startsAt': '2026-03-05T00:00:00Z',
      'expiresAt': '2026-03-07T00:00:00Z',
    };
    final document = {'schemaVersion': 1, 'announcements': [post]};
    expect(AnnouncementService.validateDocument(document).single.body, post['body']);
    document['announcements'] = [post, post];
    expect(() => AnnouncementService.validateDocument(document), throwsFormatException);
  });
}
