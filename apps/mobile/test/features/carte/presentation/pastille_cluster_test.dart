import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/carte/presentation/pastille_cluster.dart';

void main() {
  testWidgets('le cluster affiche son nombre de pins et se nomme', (
    tester,
  ) async {
    var touches = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: PastilleCluster(nombre: 3, onTap: () => touches++)),
      ),
    );

    expect(find.text('3'), findsOneWidget);
    expect(
      find.bySemanticsLabel('3 lieux, toucher pour rapprocher'),
      findsOneWidget,
    );

    await tester.tap(find.byType(PastilleCluster));
    expect(touches, 1);
  });

  testWidgets('au-delà de 99, le compteur affiche 99+', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: PastilleCluster(nombre: 150, onTap: () {})),
      ),
    );

    expect(find.text('99+'), findsOneWidget);
  });
}
