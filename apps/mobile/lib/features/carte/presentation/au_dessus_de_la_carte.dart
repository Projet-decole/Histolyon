import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

/// Une surface posée sur la carte (aperçu, slider). Ébauche : les tests
/// de #230 précèdent le code.
class AuDessusDeLaCarte extends StatelessWidget {
  const AuDessusDeLaCarte({super.key, required this.child, this.web = kIsWeb});

  final Widget child;
  final bool web;

  @override
  Widget build(BuildContext context) => child;
}
