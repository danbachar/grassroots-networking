import 'package:flutter/material.dart';

import 'address_check.dart';

void main() {
  runApp(const MaterialApp(home: WellConnectedPage()));
}

class WellConnectedPage extends StatefulWidget {
  const WellConnectedPage({super.key});

  @override
  State<WellConnectedPage> createState() => _WellConnectedPageState();
}

class _WellConnectedPageState extends State<WellConnectedPage> {
  final _lines = <String>['Checking...'];

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final lines = <String>[];
    for (final ipv6 in [true, false]) {
      final family = ipv6 ? 'IPv6' : 'IPv4';
      final ip = await discoverPublicIp(ipv6: ipv6);
      final line = ip == null
          ? '$family: none'
          : '$family: $ip  well-connected: ${isWellConnected(ip)}';
      debugPrint(line);
      lines.add(line);
    }
    setState(() => _lines
      ..clear()
      ..addAll(lines));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SelectableText(
            _lines.join('\n'),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
          ),
        ),
      ),
    );
  }
}
