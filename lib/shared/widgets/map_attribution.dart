import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';

/// Crediti della mappa. CARTO e OpenStreetMap chiedono che i loro nomi
/// siano visibili e portino alla pagina dei crediti.
///
/// Con [hold] si aprono tenendo premuto: durante la corsa un tocco
/// involontario non deve aprire il browser.
class MapAttribution extends StatelessWidget {
  const MapAttribution(this.text, {this.hold = false, this.fontSize = 10, super.key});

  final String text;
  final bool hold;
  final double fontSize;

  static final links = {
    'OpenStreetMap': Uri.parse('https://www.openstreetmap.org/copyright'),
    'CARTO': Uri.parse('https://carto.com/attribution/'),
  };

  static final _names = RegExp(links.keys.join('|'));

  static Future<void> _open(Uri url) async {
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } on Exception {
      // Nessun browser: i crediti restano leggibili.
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = OrmaText.label.copyWith(fontSize: fontSize, letterSpacing: 0.3, color: OrmaColors.grey);

    final parts = <Widget>[];
    void plain(String s) {
      if (s.isNotEmpty) parts.add(IgnorePointer(child: Text(s, style: style)));
    }

    var from = 0;
    for (final m in _names.allMatches(text)) {
      plain(text.substring(from, m.start));
      final name = m[0]!;
      final url = links[name]!;
      parts.add(
        Semantics(
          link: true,
          linkUrl: url,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: hold ? null : () => unawaited(_open(url)),
              onLongPress: hold ? () => unawaited(_open(url)) : null,
              child: Padding(
                // Zona di tocco più alta della scritta.
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  name,
                  style: style.copyWith(decoration: TextDecoration.underline, decorationColor: OrmaColors.grey),
                ),
              ),
            ),
          ),
        ),
      );
      from = m.end;
    }
    plain(text.substring(from));
    return Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: parts);
  }
}
