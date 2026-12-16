# ndk_blossom

Blossom (BUD-*) file storage support for [NDK](https://pub.dev/packages/ndk).

Upload, download, list, mirror and delete blobs on [Blossom](https://github.com/hzrd149/blossom)
servers, plus the high-level `Files` use case and the user server list (kind 10063).

This package implements the Blossom feature. It depends only on `ndk_core`; `ndk`
depends on it and wires the host's accounts, requests and broadcast use cases in
through the ports in `domain_layer/repositories/blossom_ports.dart`.

## Usage

```dart
import 'package:ndk/ndk.dart';

final ndk = Ndk.defaultConfig();

final results = await ndk.blossom.uploadBlob(
  data: bytes,
  serverUrls: ['https://cdn.example.com'],
);
```

`ndk.blossom`, `ndk.files` and `ndk.blossomUserServerList` are available from
`package:ndk/ndk.dart`, which re-exports this package's public API.
