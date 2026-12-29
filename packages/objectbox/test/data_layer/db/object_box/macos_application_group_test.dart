import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ndk_objectbox/ndk_objectbox.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('objectbox_app_group');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('macosApplicationGroup is passed to the store', () async {
    final cacheManager = DbObjectBox(
      directory: dir.path,
      macosApplicationGroup: 'more.than.19.characters',
    );

    await expectLater(
      cacheManager.dbRdy,
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.name,
          'name',
          'macosApplicationGroup',
        ),
      ),
    );
  });

  test('the store opens with a valid macosApplicationGroup', () async {
    final cacheManager = DbObjectBox(
      directory: dir.path,
      macosApplicationGroup: 'TEAMID.ndk',
    );
    await cacheManager.dbRdy;

    expect(await cacheManager.loadContactList('a' * 64), isNull);

    await cacheManager.close();
  });
}
