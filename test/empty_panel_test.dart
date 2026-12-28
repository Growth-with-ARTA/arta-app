import 'package:arta/shared/display.dart';
import 'package:arta/shared/surfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a screen reader reads empty cards one by one', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          // As on Rencana, where everything is one item of a list.
          body: _Item([
            EmptyPanel(icon: Icons.flag_rounded, text: 'Belum ada tujuan.'),
            Panel(child: Text('Lain')),
            EmptyPanel(icon: Icons.sell_rounded, text: 'Belum ada anggaran.'),
          ]),
        ),
      ),
    );
    for (final text in ['Belum ada tujuan.', 'Belum ada anggaran.']) {
      expect(tester.getSemantics(find.text(text)).label, text);
    }
    handle.dispose();
  });
}

class _Item extends StatelessWidget {
  const _Item(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      ListView(children: [Column(children: children)]);
}
