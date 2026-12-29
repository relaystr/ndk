# ndk_objectbox

Objectbox implementation for dart_ndk.

Main package: [🔗 Dart Nostr Development Kit (NDK)](https://pub.dev/packages/ndk)

## Sandboxed macOS apps

ObjectBox needs an app group to open its store in a macOS app with the App Sandbox enabled, which is the default in the Flutter template. Without it, `dbRdy` completes with `Could not open database environment [...] (1: Operation not permitted)`.

Add the group to `macos/Runner/DebugProfile.entitlements` and `macos/Runner/Release.entitlements`:

```xml
<key>com.apple.security.application-groups</key>
<array>
  <string>TEAMID.ndk</string>
</array>
```

Then pass the same ID to `DbObjectBox`:

```dart
final db = DbObjectBox(macosApplicationGroup: 'TEAMID.ndk');
await db.dbRdy;
```

By convention the ID is `<Developer team ID>.<group name>`. ObjectBox limits it to 19 characters. The other platforms ignore it.
