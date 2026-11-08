# well_connected

Prints this device's public IPv6 and IPv4 address and whether the Grassroots
stack would call it **well-connected**. Runs on Android, iOS and the web.

```
IPv6: 2a0d:6fc7:628:ca9d:c8d9:c831:56e3:f128  well-connected: true
IPv4: 2.52.35.169  well-connected: true
```

## Run

```bash
flutter pub get
flutter run -d chrome        # web
flutter run                  # connected phone (pick it from the list)
```

On a physical iPhone, open `ios/Runner.xcworkspace` in Xcode once and pick a
signing team under Runner → Signing & Capabilities.

## What it does

`lib/address_check.dart` is a port of the stack's own check (file references
are in its header). It asks seeip which address our traffic leaves from, and
calls the device well-connected iff that address is outside the reserved
ranges (private, CGNAT, link-local, documentation, …).

That is all the stack does. It never tests whether anyone can reach that
address. Behind a NAT, seeip reports the NAT's public address, which passes
the check but drops unsolicited inbound packets; a public IPv6 address behind
a router's default inbound firewall has the same problem. Both are labelled
well-connected. Closing that gap is the project.

The stack advertises `ip:port`, where the port is its local UDP port. A
browser cannot open a UDP socket, so this app shows the IP only.
