# Accounts & Signers

Manage identities via `ndk.accounts`.

## Add account

```dart
// Private key
final pubkey = Bip340.getPublicKey(privateKey);
ndk.accounts.addAccount(
  pubkey: pubkey,
  type: AccountType.privateKey,
  signer: ndk.config.eventSignerFactory.create(
    privateKey: privateKey,
    publicKey: pubkey,
  ),
);

// Read-only (public key only)
ndk.accounts.addAccount(
  pubkey: pubkey,
  type: AccountType.publicKey,
  signer: ndk.config.eventSignerFactory.create(
    privateKey: null,
    publicKey: pubkey,
  ),
);

// External signer (NIP-46, NIP-07, Amber — see ndk-flutter skill)
ndk.accounts.addAccount(
  pubkey: pubkey,
  type: AccountType.externalSigner,
  signer: yourExternalSigner,
);
```

## Switch active account

```dart
ndk.accounts.switchAccount(pubkey: pubkey);
```

## Query accounts

```dart
ndk.accounts.accounts          // Map<String, Account>
ndk.accounts.getPublicKey()    // String? — active account pubkey
ndk.accounts.hasAccount(pubkey) // bool
```

## Account types

| `AccountType` | Description |
| ------------- | ----------- |
| `privateKey` | Full signing capability |
| `publicKey` | Read-only, no signing |
| `externalSigner` | Delegates signing to external app/extension |

## Built-in signers (Dart-only)

```dart
// BIP-340 (schnorr) — default
Bip340EventSignerFactory().create(privateKey: nsec, publicKey: npub)

// Rust verifier — faster verification (requires native toolchain)
RustEventVerifier()

// Pure Dart verifier
Bip340EventVerifier()
```

## NIP-07 / NIP-55 (Amber) signers

Available in `ndk_flutter` package. See [[ndk-flutter]] accounts reference.

## Bunkers (NIP-46)

Each login below adds the account and makes it the active one.

```dart
const clientMetadata = Nip46ClientMetadata(
  name: 'My app',
  url: 'https://myapp.example',
  perms: ['sign_event:1', 'nip44_encrypt'],
);
```

### Login with a `bunker://` URL

The URL must contain at least one `relay` and a `secret`.

```dart
final connection = await ndk.accounts.loginWithBunkerUrl(
  bunkerUrl: 'bunker://...',
  bunkers: ndk.bunkers,
  clientMetadata: clientMetadata,
  authCallback: (url) {}, // open this URL in a browser
);
```

### Login with a `nostrconnect://` URL

```dart
final nostrConnect = NostrConnect(
  relays: ['wss://relay.example.com'],
  clientMetadata: clientMetadata,
);

// Show nostrConnect.nostrConnectURL (QR code or link) before awaiting the login

final connection = await ndk.accounts.loginWithNostrConnect(
  nostrConnect: nostrConnect,
  bunkers: ndk.bunkers,
  authCallback: (url) {},
);
```

### Restore a session

Both logins return a `BunkerConnection?`. Store it, otherwise the user has to connect again at each start. It contains a private key: use secure storage.

```dart
final stored = jsonEncode(connection!.toJson());

await ndk.accounts.loginWithBunkerConnection(
  connection: BunkerConnection.fromJson(jsonDecode(stored)),
  bunkers: ndk.bunkers,
  authCallback: (url) {},
);
```
