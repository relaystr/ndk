import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_drift/ndk_drift.dart';

void main() {
  test('v11 -> v12 rebuilds the folded tag index byte for byte', () async {
    final dir = Directory.systemTemp.createTempSync('ndk_drift_v12');
    final file = File('${dir.path}/cache.sqlite');
    final pubKey = 'a' * 64;
    final event = Nip01Event(
      pubKey: pubKey,
      kind: 30023,
      tags: [
        ['d', 'Article-A'],
      ],
      content: '',
      createdAt: 100,
    );

    final firstDb = NdkCacheDatabase.forTesting(NativeDatabase(file));
    final first = DriftCacheManager(firstDb);
    await first.saveEvent(event);
    // Simulate the folded index the previous schema wrote.
    await firstDb.customStatement(
      r"UPDATE event_tags SET value = lower(trim(value))",
    );
    await firstDb.customStatement('PRAGMA user_version = 11');
    await firstDb.close();

    final secondDb = NdkCacheDatabase.forTesting(NativeDatabase(file));
    final second = DriftCacheManager(secondDb);

    expect(
      (await second.loadEvents(
        tags: {
          'd': ['Article-A'],
        },
      )).map((e) => e.id),
      [event.id],
    );
    expect(
      await second.loadEvents(
        tags: {
          'd': ['article-a'],
        },
      ),
      isEmpty,
    );

    await secondDb.close();
    dir.deleteSync(recursive: true);
  });
}
