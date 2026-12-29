import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart' hide Digest;

import 'package:convert/convert.dart';

import '../../../config/cashu_config.dart';

import 'package:ndk_core/shared/nips/nip01/bip340.dart';

import '../../entities/cashu/cashu_keyset.dart';
import '../../entities/cashu/cashu_blinded_message.dart';
import '../../entities/cashu/cashu_proof.dart';

class CashuTools {
  static String composeUrl({
    required String mintUrl,
    required String path,
    String version = '${CashuConfig.NUT_VERSION}/',
  }) {
    return '$mintUrl/$version$path';
  }

  /// Order `n` of the secp256k1 group.
  static final BigInt secp256k1N = BigInt.parse(
    'FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141',
    radix: 16,
  );

  static final List<ECPoint> _gPowersOf2 = _precomputeGPowersOf2();

  static List<ECPoint> _precomputeGPowersOf2() {
    final powers = <ECPoint>[];
    var current = getG();

    for (var i = 0; i < 256; i++) {
      powers.add(current);
      current = (current + current)!; // Double the point
    }

    return powers;
  }

  /// Fast G multiplication using pre-computed table.
  ///
  /// [scalar] must be a valid secp256k1 scalar in the range `1..n-1`; anything
  /// else is rejected. This prevents a zero scalar from silently being treated
  /// as one (which would return `G` instead of the point at infinity) and an
  /// oversized scalar from indexing past the pre-computed table.
  static ECPoint fastGMultiply(BigInt scalar) {
    if (scalar <= BigInt.zero || scalar >= secp256k1N) {
      throw ArgumentError.value(
        scalar,
        'scalar',
        'Must be in the range 1..n-1',
      );
    }

    ECPoint? result;

    // Binary method: iterate through bits of scalar
    var tempScalar = scalar;
    var bitIndex = 0;

    while (tempScalar > BigInt.zero) {
      // Check if least significant bit is 1
      if ((tempScalar & BigInt.one) == BigInt.one) {
        result = result == null
            ? _gPowersOf2[bitIndex]
            : (result + _gPowersOf2[bitIndex])!;
      }

      tempScalar = tempScalar >> 1; // Right shift (divide by 2)
      bitIndex++;
    }

    return result!;
  }

  /// Splits an amount into a list of powers of two.
  /// eg, 5 will be split into [1, 4]
  static List<int> splitAmount(int value) {
    return [
      for (int i = 0; value > 0; i++, value >>= 1)
        if (value & 1 == 1) 1 << i,
    ];
  }

  static ECPoint getG() {
    return ECCurve_secp256k1().G;
  }

  static ECPoint hashToCurve(String hash) {
    const maxAttempt = 65536;

    final hashBytes = Uint8List.fromList(utf8.encode(hash));
    Uint8List msgToHash = Uint8List.fromList([
      ...CashuConfig.DOMAIN_SEPARATOR_HashToCurve.codeUnits,
      ...hashBytes,
    ]);

    var digest = SHA256Digest();
    Uint8List msgHash = digest.process(msgToHash);

    for (int counter = 0; counter < maxAttempt; counter++) {
      Uint8List counterBytes = Uint8List(4)
        ..buffer.asByteData().setUint32(0, counter, Endian.little);
      Uint8List bytesToHash = Uint8List.fromList([...msgHash, ...counterBytes]);

      Uint8List hash = digest.process(bytesToHash);

      try {
        String pointXHex = '02${hex.encode(hash)}';
        ECPoint point = pointFromHexString(pointXHex);
        return point;
      } catch (_) {
        continue;
      }
    }

    throw Exception('Failed to find a valid point after $maxAttempt attempts');
  }

  static ECPoint pointFromHexString(String hexString) {
    final curve = ECCurve_secp256k1();
    final bytes = hex.decode(hexString);

    return curve.curve.decodePoint(bytes)!;
  }

  static String ecPointToHex(ECPoint point, {bool compressed = true}) {
    return point
        .getEncoded(compressed)
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static String createMintSignature({
    required String quote,
    required List<CashuBlindedMessage> blindedMessagesOutputs,
    required String privateKeyHex,
  }) {
    final StringBuffer messageBuffer = StringBuffer();

    // add quote id
    messageBuffer.write(quote);

    // add each B_ field(hex strings)
    for (final output in blindedMessagesOutputs) {
      messageBuffer.write(output.blindedMessage);
    }

    final String messageToSign = messageBuffer.toString();

    // hash the message
    final Uint8List messageBytes = utf8.encode(messageToSign);
    final Digest messageHash = sha256.convert(messageBytes);
    final String messageHashHex = messageHash.toString();

    final String signature = Bip340.sign(messageHashHex, privateKeyHex);

    return signature;
  }

  static Uint8List hexToBytes(String hex) {
    return Uint8List.fromList(
      List.generate(
        hex.length ~/ 2,
        (i) => int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16),
      ),
    );
  }

  static String bytesToHex(Uint8List bytes) {
    return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join('');
  }

  /// Filters keysets by unit and returns the active keyset.
  /// Throws an exception if no keysets are found with the specified unit
  /// or if no active keyset is found.
  static CahsuKeyset filterKeysetsByUnitActive({
    required List<CahsuKeyset> keysets,
    required String unit,
  }) {
    final keysetsFiltered = keysets
        .where((keyset) => keyset.unit == unit)
        .toList();

    if (keysetsFiltered.isEmpty) {
      throw Exception('No keysets found with unit: $unit');
    }

    try {
      return keysetsFiltered.firstWhere((keyset) => keyset.active);
    } catch (_) {
      throw Exception('No active keyset found for unit: $unit');
    }
  }

  /// filters keysets by unit
  static List<CahsuKeyset> filterKeysetsByUnit({
    required List<CahsuKeyset> keysets,
    required String unit,
  }) {
    return keysets.where((keyset) => keyset.unit == unit).toList();
  }

  /// Sums the amounts of all proofs in the list. \
  /// Returns the total amount.
  static int sumOfProofs({required List<CashuProof> proofs}) {
    return proofs.fold(0, (sum, proof) => sum + proof.amount);
  }

  /// Calculates the number of blank outputs needed for a given fee reserve.
  static int calculateNumberOfBlankOutputs(int feeReserveSat) {
    if (feeReserveSat < 0) {
      throw Exception("Fee reserve can't be negative.");
    }

    if (feeReserveSat == 0) {
      return 0;
    }

    return max((log(feeReserveSat) / ln2).ceil(), 1);
  }

  static List<CashuProof> filterProofsByUnit({
    required List<CashuProof> proofs,
    required String unit,
    required List<CahsuKeyset> keysets,
  }) {
    return proofs.where((proof) {
      final keyset = keysets.firstWhere(
        (keyset) => keyset.id == proof.keysetId,
        orElse: () => throw Exception('Keyset not found for proof: $proof'),
      );
      return keyset.unit == unit;
    }).toList();
  }
}
