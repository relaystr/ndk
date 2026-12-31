import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ndk/entities.dart';
import 'package:ndk_drift/ndk_drift.dart';

void main() {
  for (final hasColumn in [false, true]) {
    test('v12 -> v13 dates relay sets, column there: $hasColumn', () async {
      final dir = Directory.systemTemp.createTempSync('ndk_drift_v13');
      final file = File('${dir.path}/cache.sqlite');
      RelaySet named(String name) => RelaySet(
        name: name,
        pubKey: '',
        direction: RelayDirection.outbox,
        relaysMap: {},
        createdAt: 1700000000,
      );

      final firstDb = NdkCacheDatabase.forTesting(NativeDatabase(file));
      await DriftCacheManager(firstDb).saveRelaySet(named('old'));
      if (!hasColumn) {
        await firstDb.customStatement(
          'ALTER TABLE relay_sets DROP COLUMN created_at',
        );
      }
      await firstDb.customStatement('PRAGMA user_version = 12');
      await firstDb.close();

      final secondDb = NdkCacheDatabase.forTesting(NativeDatabase(file));
      final second = DriftCacheManager(secondDb);
      final old = await second.loadRelaySet('old', '');
      expect(old!.createdAt, hasColumn ? 1700000000 : isNull);
      await second.saveRelaySet(named('new'));
      expect((await second.loadRelaySet('new', ''))!.createdAt, 1700000000);

      await secondDb.close();
      dir.deleteSync(recursive: true);
    });
  }
}
