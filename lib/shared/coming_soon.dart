import 'package:flutter/material.dart';

import 'display.dart';
import 'surfaces.dart';
import 'theme.dart';

/// What a menu will hold later. Nothing here can be tapped yet.
class ComingSoon extends StatelessWidget {
  const ComingSoon(this.items, {super.key});

  final List<(IconData icon, String title, String about)> items;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.only(top: 16, bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: GroupLabel('Segera hadir'),
        ),
        for (final (icon, title, about) in items)
          PanelRow(
            leading: IconTile(icon, color: artaColors.onSurfaceVariant),
            title: title,
            subtitle: about,
          ),
      ],
    ),
  );
}
