import 'dart:async';

import 'package:ai_vlog_app/data/diary_entry/diary_repository.dart';
import 'package:ai_vlog_app/net/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('render retry reuses its request ID after a lost response', () async {
    final client = _LostResponseClient();
    addTearDown(client.close);
    final repository = ApiDiaryRepository(apiClient: client);

    await expectLater(
      repository.triggerRender('entry-1'),
      throwsA(isA<TimeoutException>()),
    );
    final retried = await repository.triggerRender('entry-1');
    await repository.triggerRender('entry-1');

    expect(retried.id, 'job-1');
    expect(client.requestIds[1], client.requestIds[0]);
    expect(client.requestIds[2], isNot(client.requestIds[0]));
  });
}

class _LostResponseClient extends ApiClient {
  final requestIds = <String>[];

  @override
  Future<T> request<T>(
    String path, {
    String method = 'GET',
    Object? body,
    Map<String, dynamic>? queryParameters,
    Set<int> expected = const {200},
  }) async {
    requestIds.add((body as Map<String, String>)['request_id']!);
    if (requestIds.length == 1) throw TimeoutException('Lost response');
    return <String, dynamic>{'id': 'job-1', 'entry_id': 'entry-1'} as T;
  }
}
