import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ndk_objectbox/data_layer/db/object_box/db_init_object_box.dart';
import 'package:ndk_objectbox/ndk_objectbox.dart';
import 'package:objectbox/internal.dart' as obx_int;
import 'package:objectbox/objectbox.dart';

/// Creates a store at [dir] with the model of ndk_objectbox 0.2.7, whose
/// entity UIDs differ from the model regenerated in 0.3.0.
void createLegacyStore(String dir) {
  final json = jsonDecode(
    File('test/fixtures/objectbox-model-ndk_objectbox-0.2.7.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final model = obx_int.ModelInfo.fromMap(json);
  Store(obx_int.ModelDefinition(model, {}), directory: dir).close();
}

void main() {
  late Directory parent;

  setUp(() async {
    parent = await Directory.systemTemp.createTemp('objectbox_incompatible');
  });

  tearDown(() async {
    try {
      await parent.delete(recursive: true);
    } catch (_) {}
  });

  test('a store with an incompatible schema is moved aside', () async {
    final dbPath = '${parent.path}/ndk-obx-default';
    createLegacyStore(dbPath);

    final cacheManager = DbObjectBox(directory: dbPath);
    await cacheManager.dbRdy.timeout(const Duration(seconds: 10));

    // the new, empty store works
    expect(await cacheManager.loadContactList('a' * 64), isNull);

    // the old store is kept next to it
    final moved = parent.listSync().whereType<Directory>().where(
      (d) => d.path.contains(
        'ndk-obx-default${ObjectBoxInit.incompatibleStoreSuffix}',
      ),
    );
    expect(moved, hasLength(1));
    expect(moved.single.listSync(), isNotEmpty);

    await cacheManager.close();
  });

  test(
    'dbRdy completes with an error when the store cannot be opened',
    () async {
      // a file where the store directory should be
      final blocked = File('${parent.path}/blocked')..writeAsStringSync('x');
      final cacheManager = DbObjectBox(directory: blocked.path);
      await expectLater(
        cacheManager.dbRdy.timeout(const Duration(seconds: 10)),
        throwsA(isNot(isA<TimeoutException>())),
      );
    },
  );
}
