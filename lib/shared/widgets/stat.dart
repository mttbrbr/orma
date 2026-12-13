import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_scheme_scope.dart';
import '../../core/theme/orma_text.dart';

/// Etichetta piccola + numero grande che si adatta allo spazio.
class Stat extends StatelessWidget {
  const Stat({
    required this.label,
    required this.value,
    this.unit,
    this.style = OrmaText.number,
    this.align = CrossAxisAlignment.start,
    this.onTap,
    this.dimmed = false,
    super.key,
  });

  /// Valore non disponibile (es. ritmo da fermi): mostrato in grigio.
  final bool dimmed;

  final String label;
  final String value;
  final String? unit;
  final TextStyle style;
  final CrossAxisAlignment align;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = OrmaSchemeScope.of(context);
    final content = Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: OrmaText.label.copyWith(color: scheme.secondary)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: align == CrossAxisAlignment.end
              ? Alignment.centerRight
              : align == CrossAxisAlignment.center
                  ? Alignment.center
                  : Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: style.copyWith(color: dimmed ? scheme.secondary : scheme.foreground),
              ),
              if (unit != null) ...[
                const SizedBox(width: 6),
                Text(
                  unit!,
                  style: OrmaText.label.copyWith(
                    color: scheme.secondary,
                    fontSize: (style.fontSize ?? 56) * 0.28,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    if (onTap == null) return content;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: content);
  }
}
