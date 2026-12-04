import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Squelette (#98) : les tests d'abord.
typedef ConstructeurCarte = Widget Function(String style);

Widget _aucuneCarte(String style) => const SizedBox.shrink();

class FondCarte extends ConsumerWidget {
  const FondCarte({super.key, this.constructeur = _aucuneCarte});

  final ConstructeurCarte constructeur;

  @override
  Widget build(BuildContext context, WidgetRef ref) => const SizedBox.shrink();
}
