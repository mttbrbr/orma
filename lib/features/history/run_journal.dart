import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../data/models/shoe.dart';
import '../../data/providers.dart';
import '../../data/repositories/run_repository.dart';
import '../../l10n/gen/app_localizations.dart';

/// Diario della corsa: sforzo percepito, scarpe e nota.
class RunJournal extends ConsumerStatefulWidget {
  const RunJournal({required this.run, super.key});

  final Run run;

  @override
  ConsumerState<RunJournal> createState() => _RunJournalState();
}

class _RunJournalState extends ConsumerState<RunJournal> {
  late final _note = TextEditingController(text: widget.run.note ?? '');
  late int? _rpe = widget.run.rpe;
  late String? _shoeId = widget.run.shoeId;
  Timer? _debounce;

  // Letto subito: in dispose() non si può più usare ref.
  late final RunRepository _repo;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(runRepositoryProvider);
  }

  @override
  void dispose() {
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
      unawaited(_save());
    }
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() => _repo.updateRunMeta(widget.run.id, note: _note.text, rpe: _rpe, shoeId: _shoeId);

  void _noteChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () => unawaited(_save()));
  }

  void _setRpe(int v) {
    setState(() => _rpe = _rpe == v ? null : v);
    unawaited(_save());
  }

  Future<void> _pickShoe(List<ShoeUsage> shoes) async {
    final l = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: OrmaColors.black,
      shape: const Border(top: BorderSide(color: OrmaColors.white, width: 1.5)),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final s in shoes.where((s) => !s.shoe.retired || s.shoe.id == _shoeId))
              ListTile(
                title: Text(s.shoe.name.toUpperCase(), style: OrmaText.label.copyWith(fontSize: 18)),
                trailing: Text('${s.totalKm.round()} km', style: OrmaText.numberSmall.copyWith(fontSize: 18)),
                selected: s.shoe.id == _shoeId,
                selectedColor: OrmaColors.white,
                onTap: () => Navigator.pop(context, s.shoe.id),
              ),
            ListTile(
              title: Text(l.shoeNone, style: OrmaText.label.copyWith(fontSize: 18, color: OrmaColors.grey)),
              onTap: () => Navigator.pop(context, ''),
            ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    setState(() => _shoeId = picked.isEmpty ? null : picked);
    unawaited(_save());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final shoes = ref.watch(shoesProvider).value ?? const <ShoeUsage>[];
    final shoe = shoes.where((s) => s.shoe.id == _shoeId).firstOrNull;
    final label = OrmaText.label.copyWith(color: OrmaColors.grey);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.effort, style: label),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var v = 1; v <= 10; v++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: _rpe == v,
                    child: GestureDetector(
                      onTap: () => _setRpe(v),
                      child: Container(
                        height: 40,
                        margin: EdgeInsets.only(right: v < 10 ? 4 : 0),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _rpe != null && v <= _rpe! ? OrmaColors.white : OrmaColors.black,
                          border: Border.all(color: v == _rpe ? OrmaColors.white : OrmaColors.greyDark),
                        ),
                        child: Text(
                          '$v',
                          style: OrmaText.numberSmall.copyWith(
                            fontSize: 18,
                            color: _rpe != null && v <= _rpe! ? OrmaColors.black : OrmaColors.grey,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (_rpe != null) ...[
            const SizedBox(height: 6),
            Text(rpeLabel(l, _rpe!), style: OrmaText.body.copyWith(fontSize: 15, color: OrmaColors.grey)),
          ],
          const SizedBox(height: 18),
          if (shoes.isNotEmpty) ...[
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _pickShoe(shoes),
              child: Row(
                children: [
                  Text(l.shoes, style: label),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      shoe == null ? l.shoeNone : '${shoe.shoe.name.toUpperCase()} · ${shoe.totalKm.round()} km',
                      style: OrmaText.label.copyWith(
                        fontSize: 17,
                        color: shoe == null ? OrmaColors.grey : OrmaColors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (shoe?.worn ?? false)
                    Text(l.shoeWorn, style: OrmaText.label.copyWith(color: OrmaColors.white, fontSize: 12)),
                  const Icon(Icons.expand_more_rounded, color: OrmaColors.grey),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _note,
            onChanged: _noteChanged,
            minLines: 1,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            style: OrmaText.body.copyWith(color: OrmaColors.white),
            cursorColor: OrmaColors.white,
            decoration: InputDecoration(
              hintText: l.noteHint,
              hintStyle: OrmaText.body.copyWith(color: OrmaColors.greyDark),
              enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: OrmaColors.greyDark)),
              focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: OrmaColors.white, width: 2)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Diario in sola lettura (PC): solo le voci compilate.
class RunJournalView extends ConsumerWidget {
  const RunJournalView({required this.run, super.key});

  final Run run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final shoes = ref.watch(shoesProvider).value ?? const <ShoeUsage>[];
    final shoe = shoes.where((s) => s.shoe.id == run.shoeId).firstOrNull;
    final value = OrmaText.label.copyWith(fontSize: 17, color: OrmaColors.white);

    Widget row(String label, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Text(label, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: value, overflow: TextOverflow.ellipsis)),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (run.rpe case final rpe?) row(l.effort, '$rpe · ${rpeLabel(l, rpe)}'),
          if (shoe != null) row(l.shoes, '${shoe.shoe.name.toUpperCase()} · ${shoe.totalKm.round()} km'),
          if (run.note case final note?)
            SelectableText(note, style: OrmaText.body.copyWith(color: OrmaColors.white)),
        ],
      ),
    );
  }
}

/// Scala dello sforzo percepito (RPE).
String rpeLabel(AppLocalizations l, int rpe) => switch (rpe) {
      <= 2 => l.rpeEasy,
      <= 4 => l.rpeModerate,
      <= 6 => l.rpeHard,
      <= 8 => l.rpeVeryHard,
      _ => l.rpeMax,
    };
