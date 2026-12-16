import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ndk/entities.dart';
import 'package:ndk_objectbox/data_layer/db/object_box/db_init_object_box.dart';
import 'package:ndk_objectbox/data_layer/db/object_box/schema/db_nip_01_event.dart';
import 'package:ndk_objectbox/ndk_objectbox.dart';

void main() {
  test('opening rewrites a folded tag index byte for byte', () async {
    final dir = await Directory.systemTemp.createTemp('objectbox_reindex');
    final event = Nip01Event(
      pubKey: 'a' * 64,
      kind: 30023,
      tags: [
        ['d', 'Article-A'],
      ],
      content: '',
      createdAt: 1,
    );

    final init = await ObjectBoxInit.create(directory: dir.path);
    final box = init.store.box<DbNip01Event>();
    final dbEvent = DbNip01Event.fromNdk(event);
    box.put(dbEvent);
    // Simulate the folded index the previous build wrote.
    dbEvent.tagsIndex = ['d:article-a'];
    box.put(dbEvent);
    init.store.close();

    final cache = DbObjectBox(directory: dir.path);
    await cache.dbRdy;

    expect(
      (await cache.loadEvents(
        tags: {
          'd': ['Article-A'],
        },
      )).map((e) => e.id),
      [event.id],
    );
    expect(
      await cache.loadEvents(
        tags: {
          'd': ['article-a'],
        },
      ),
      isEmpty,
    );

    await cache.close();
    await dir.delete(recursive: true);
  });
}
