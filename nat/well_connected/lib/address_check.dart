// Port of the well-connected check in grassroots_networking:
//   lib/src/transport/address_utils.dart   (isGloballyRoutableIPv4/IPv6)
//   lib/src/transport/public_address_discovery.dart (seeip lookup)
//   lib/src/store/transports_state.dart    (isWellConnected)
//
// The originals use dart:io's InternetAddress, which does not exist on the
// web. This port works on raw bytes from Uri.parseIPv4Address /
// Uri.parseIPv6Address (dart:core), so it runs on phones and in browsers.
// The rules are unchanged.

import 'dart:convert';

import 'package:http/http.dart' as http;

/// Ask seeip which address our traffic leaves from.
///
/// The stack queries `https://ipv4.seeip.org` / `https://ipv6.seeip.org`.
/// Those plain-text endpoints send no CORS header, so a browser refuses to
/// read them; the `/jsonip` endpoints on the same hosts do. Returns null when
/// the device has no address of that family (the request fails).
Future<String?> discoverPublicIp({required bool ipv6}) async {
  final url = ipv6
      ? 'https://ipv6.seeip.org/jsonip'
      : 'https://ipv4.seeip.org/jsonip';
  try {
    final response =
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) return null;
    final ip = (jsonDecode(response.body) as Map<String, dynamic>)['ip'];
    return ip is String && ip.isNotEmpty ? ip : null;
  } catch (_) {
    return null;
  }
}

/// The stack's definition: a device is well-connected iff its public
/// address is globally routable. Nothing here tests reachability.
bool isWellConnected(String ip) =>
    ip.contains(':') ? isGloballyRoutableIPv6(ip) : isGloballyRoutableIPv4(ip);

/// Excludes 0/8, loopback, link-local, RFC1918, CGNAT (100.64/10),
/// 192.0.0/24, documentation nets, benchmarking, multicast and reserved.
bool isGloballyRoutableIPv4(String ip) {
  final List<int> bytes;
  try {
    bytes = Uri.parseIPv4Address(ip);
  } on FormatException {
    return false;
  }

  final a = bytes[0];
  final b = bytes[1];

  if (a == 0) return false;
  if (a == 10) return false;
  if (a == 100 && b >= 64 && b <= 127) return false;
  if (a == 127) return false;
  if (a == 169 && b == 254) return false;
  if (a == 172 && b >= 16 && b <= 31) return false;
  if (a == 192 && b == 0 && bytes[2] == 0) return false;
  if (a == 192 && b == 168) return false;
  if (a == 192 && b == 0 && bytes[2] == 2) return false;
  if (a == 198 && (b == 18 || b == 19)) return false;
  if (a == 198 && b == 51 && bytes[2] == 100) return false;
  if (a == 203 && b == 0 && bytes[2] == 113) return false;
  if (a >= 224) return false;

  return true;
}

/// Excludes ::, ::1, link-local, ULA, multicast, IPv4-mapped,
/// IPv4-compatible, documentation, Teredo and 6to4.
bool isGloballyRoutableIPv6(String ip) {
  final List<int> bytes;
  try {
    bytes = Uri.parseIPv6Address(ip);
  } on FormatException {
    return false;
  }

  // Unspecified (::)
  if (bytes.every((b) => b == 0)) return false;

  // Loopback (::1)
  if (bytes.sublist(0, 15).every((b) => b == 0) && bytes[15] == 1) {
    return false;
  }

  // Link-local (fe80::/10). The stack calls dart:io's isLinkLocal, which
  // tests fe80::/12 and fec0::/12 instead, so it disagrees for fe90-fecf.
  if (bytes[0] == 0xFE && (bytes[1] & 0xC0) == 0x80) return false;

  // Unique Local Address / ULA (fc00::/7)
  if ((bytes[0] & 0xFE) == 0xFC) return false;

  // Multicast (ff00::/8)
  if (bytes[0] == 0xFF) return false;

  // IPv4-mapped (::ffff:x.x.x.x)
  if (bytes.sublist(0, 10).every((b) => b == 0) &&
      bytes[10] == 0xFF &&
      bytes[11] == 0xFF) {
    return false;
  }

  // IPv4-compatible (::x.x.x.x), deprecated
  if (bytes.sublist(0, 12).every((b) => b == 0)) return false;

  // Documentation (2001:db8::/32)
  if (bytes[0] == 0x20 &&
      bytes[1] == 0x01 &&
      bytes[2] == 0x0D &&
      bytes[3] == 0xB8) {
    return false;
  }

  // Teredo (2001:0000::/32)
  if (bytes[0] == 0x20 &&
      bytes[1] == 0x01 &&
      bytes[2] == 0x00 &&
      bytes[3] == 0x00) {
    return false;
  }

  // 6to4 (2002::/16)
  if (bytes[0] == 0x20 && bytes[1] == 0x02) return false;

  return true;
}
