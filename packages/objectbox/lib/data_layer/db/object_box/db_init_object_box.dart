import 'dart:io';

import 'package:ndk/ndk.dart' show Logger;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../objectbox.g.dart'; // created by `flutter pub run build_runner build`

class ObjectBoxInit {
  /// The Store of this app.
  late final Store store;

  ObjectBoxInit._create(this.store) {
    // Add any additional setup code, e.g. build queries.
  }

  /// Create an instance of ObjectBox to use throughout the app.
  /// [directory] optional custom directory for the database (useful for testing)
  /// [macosApplicationGroup] app group ID, required in a sandboxed macOS app
  /// (see [Store.new])
  ///
  /// If the store on disk was created with a model this one cannot open (a
  /// [SchemaException], e.g. a store from ndk_objectbox 0.2.x, whose model
  /// was regenerated with new UIDs in 0.3.0), it is moved aside with
  /// [incompatibleStoreSuffix] and an empty store is created in its place.
  /// The old files are kept, not deleted.
  static Future<ObjectBoxInit> create({
    String? directory,
    String? macosApplicationGroup,
  }) async {
    final String dbPath;
    if (directory != null) {
      dbPath = directory;
    } else {
      final docsDir = await getApplicationDocumentsDirectory();
      dbPath = p.join(docsDir.path, "ndk-obx-default");
    }
    // Future<Store> openStore() {...} is defined in the generated objectbox.g.dart
    Future<Store> open() => openStore(
      directory: dbPath,
      macosApplicationGroup: macosApplicationGroup,
    );
    try {
      return ObjectBoxInit._create(await open());
    } on SchemaException catch (e) {
      final movedTo = await moveIncompatibleStore(dbPath);
      Logger.log.w(
        () =>
            'ObjectBox store at $dbPath has an incompatible schema ($e); '
            'moved it to $movedTo and created an empty store',
      );
      return ObjectBoxInit._create(await open());
    }
  }

  /// Suffix of a store directory moved aside by [create].
  static const String incompatibleStoreSuffix = '.incompatible-';

  /// Renames the store directory at [dbPath] to
  /// `<dbPath>.incompatible-<millis>` and returns the new path.
  static Future<String> moveIncompatibleStore(String dbPath) async {
    final target =
        '$dbPath$incompatibleStoreSuffix${DateTime.now().millisecondsSinceEpoch}';
    await Directory(dbPath).rename(target);
    return target;
  }

  /// attaches to a existing running db, usefull for isolates
  static Future<ObjectBoxInit> attach({String? directory}) async {
    final String dbPath;
    if (directory != null) {
      dbPath = directory;
    } else {
      final docsDir = await getApplicationDocumentsDirectory();
      dbPath = p.join(docsDir.path, "ndk-obx-default");
    }

    final store = Store.attach(getObjectBoxModel(), dbPath);

    return ObjectBoxInit._create(store);
  }
}
