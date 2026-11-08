# How the stack decides a device is well-connected

## This device — `lib/src/store/transports_state.dart:94`

```dart
/// Whether this device has a publicly routable address.
bool get hasPublicAddress =>
    publicAddress != null && isGloballyRoutableAddress(publicAddress!);

/// Whether this device is well-connected: it has a globally routable UDP
/// address and can advertise itself as a signaling facilitator.
bool get isWellConnected => hasPublicAddress;
```

`publicAddress` comes from an HTTP lookup to `ipv4.seeip.org` / `ipv6.seeip.org`
(`lib/src/transport/public_address_discovery.dart:41`).

## A friend — `lib/src/store/peers_state.dart:245`, `:442`

```dart
/// Whether this peer has any publicly routable UDP candidate.
bool get hasPublicUdpAddress =>
    allUdpAddressCandidates.any(isGloballyRoutableAddress);

bool get isWellConnected => hasPublicUdpAddress;

/// Well-connected friends that can serve as signaling nodes
List<PeerState> get wellConnectedFriends => peers.values
    .where((p) => p.isFriend && p.isWellConnected && p.hasKnownAddress)
    .toList();
```

## The address check — `lib/src/transport/address_utils.dart:138`

```dart
bool isGloballyRoutableIPv4(InternetAddress addr) {
  if (addr.type != InternetAddressType.IPv4) return false;
  final bytes = addr.rawAddress;
  if (bytes.length != 4) return false;
  if (addr.isLoopback) return false;

  final a = bytes[0];
  final b = bytes[1];

  if (a == 0) return false;
  if (a == 10) return false;
  if (a == 100 && b >= 64 && b <= 127) return false; // CGNAT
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
```

`isGloballyRoutableIPv6` (`address_utils.dart:185`) is the same idea: it rejects
loopback, link-local, ULA (`fc00::/7`), multicast, documentation, Teredo and 6to4.

## Gap for the NAT project

seeip reports the address our traffic leaves from. Behind a NAT that is the NAT's
public address, which passes the check above but does not accept unsolicited
inbound packets. A public IPv6 address behind a default inbound firewall has
the same problem. Both get labelled well-connected and offered to friends as a
signaling node, yet neither can be dialled.
