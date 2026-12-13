import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/shoe.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';

/// Scarpe: km percorsi, soglia di sostituzione, scarpe predefinite.
class ShoesScreen extends ConsumerWidget {
  const ShoesScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [Shoe? shoe]) async {
    final result = await showDialog<_ShoeEdit>(
      context: context,
      builder: (_) => _ShoeDialog(
        shoe: shoe,
        isDefault: shoe != null && ref.read(settingsProvider).defaultShoeId == shoe.id,
      ),
    );
    if (result == null) return;
    final s = result.shoe;
    await ref.read(runRepositoryProvider).upsertShoe(s);
    final current = ref.read(settingsProvider).defaultShoeId;
    final makeDefault = result.isDefault && !s.retired;
    if (makeDefault && current != s.id) {
      await ref.read(settingsProvider.notifier).update((x) => x.copyWith(defaultShoeId: s.id));
    } else if (!makeDefault && current == s.id) {
      await ref.read(settingsProvider.notifier).update((x) => x.copyWith(defaultShoeId: ''));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final shoes = ref.watch(shoesProvider);
    final defaultId = ref.watch(settingsProvider.select((s) => s.defaultShoeId));

    return Scaffold(
      appBar: AppBar(
        title: Text(l.shoes),
        actions: [
          IconButton(tooltip: l.shoeAdd, icon: const Icon(Icons.add_rounded), onPressed: () => _edit(context, ref)),
        ],
      ),
      body: switch (shoes) {
        AsyncData(:final value) when value.isEmpty => Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                l.shoesEmpty,
                textAlign: TextAlign.center,
                style: OrmaText.body.copyWith(color: OrmaColors.grey),
              ),
            ),
          ),
        AsyncData(:final value) => ListView.separated(
            padding: const EdgeInsets.only(bottom: 32),
            itemCount: value.length,
            separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
            itemBuilder: (context, i) => _ShoeTile(
              usage: value[i],
              isDefault: value[i].shoe.id == defaultId,
              onTap: () => _edit(context, ref, value[i].shoe),
            ),
          ),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _ShoeTile extends StatelessWidget {
  const _ShoeTile({required this.usage, required this.isDefault, required this.onTap});

  final ShoeUsage usage;
  final bool isDefault;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = usage.shoe;
    final dim = s.retired;
    final fg = dim ? OrmaColors.grey : OrmaColors.white;
    final tags = [
      if (isDefault) l.shoeDefault,
      if (s.retired) l.shoeRetired,
      if (usage.worn && !s.retired) l.shoeWorn,
    ];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(s.name.toUpperCase(), style: OrmaText.label.copyWith(fontSize: 18, color: fg)),
                ),
                Text('${usage.totalKm.round()}', style: OrmaText.numberSmall.copyWith(color: fg)),
                Text(' / ${s.limitKm.round()} km', style: OrmaText.label.copyWith(color: OrmaColors.grey)),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              height: 4,
              color: OrmaColors.greyDark,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: s.limitKm <= 0 ? 1 : math.min(1, usage.totalKm / s.limitKm),
                child: Container(color: fg),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              [l.runsCount(usage.runs), ...tags].join(' · '),
              style: OrmaText.label.copyWith(color: OrmaColors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShoeEdit {
  const _ShoeEdit(this.shoe, {required this.isDefault});
  final Shoe shoe;
  final bool isDefault;
}

class _ShoeDialog extends StatefulWidget {
  const _ShoeDialog({required this.shoe, required this.isDefault});
  final Shoe? shoe;
  final bool isDefault;

  @override
  State<_ShoeDialog> createState() => _ShoeDialogState();
}

class _ShoeDialogState extends State<_ShoeDialog> {
  late final _name = TextEditingController(text: widget.shoe?.name ?? '');
  late final _limit = TextEditingController(text: '${(widget.shoe?.limitKm ?? 700).round()}');
  late final _start = TextEditingController(text: '${(widget.shoe?.startKm ?? 0).round()}');
  late bool _default = widget.shoe == null || widget.isDefault;
  late bool _retired = widget.shoe?.retired ?? false;

  @override
  void dispose() {
    _name.dispose();
    _limit.dispose();
    _start.dispose();
    super.dispose();
  }

  void _ok() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final limit = double.tryParse(_limit.text) ?? 700;
    final start = double.tryParse(_start.text) ?? 0;
    final base = widget.shoe ?? Shoe(id: const Uuid().v4(), name: name, createdAt: DateTime.now().toUtc());
    Navigator.pop(
      context,
      _ShoeEdit(
        base.copyWith(name: name, limitKm: limit, startKm: start, retired: _retired),
        isDefault: _default,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    InputDecoration deco(String label) => InputDecoration(
          labelText: label,
          labelStyle: OrmaText.body.copyWith(color: OrmaColors.grey),
          floatingLabelStyle: OrmaText.label.copyWith(color: OrmaColors.grey),
          enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: OrmaColors.greyDark)),
          focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: OrmaColors.white, width: 2)),
        );
    final numbers = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)];
    return AlertDialog(
      title: Text(widget.shoe == null ? l.shoeAdd : l.shoeEdit),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: widget.shoe == null,
              textCapitalization: TextCapitalization.words,
              decoration: deco(l.shoeName),
            ),
            TextField(
              controller: _limit,
              keyboardType: TextInputType.number,
              inputFormatters: numbers,
              decoration: deco(l.shoeLimit),
            ),
            TextField(
              controller: _start,
              keyboardType: TextInputType.number,
              inputFormatters: numbers,
              decoration: deco(l.shoeStartKm),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.shoeDefault, style: OrmaText.label),
              value: _default && !_retired,
              onChanged: _retired ? null : (v) => setState(() => _default = v),
            ),
            if (widget.shoe != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.shoeRetired, style: OrmaText.label),
                value: _retired,
                onChanged: (v) => setState(() => _retired = v),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(onPressed: _ok, child: Text(l.save)),
      ],
    );
  }
}

/// Riga delle impostazioni che apre le scarpe.
class ShoesSettingsRow extends ConsumerWidget {
  const ShoesSettingsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final shoes = ref.watch(shoesProvider).value ?? const <ShoeUsage>[];
    final worn = shoes.where((s) => s.worn && !s.shoe.retired).length;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => unawaited(
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ShoesScreen())),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              shoes.isEmpty ? l.shoesHint : (worn > 0 ? l.shoesWornCount(worn) : l.shoesCount(shoes.length)),
              style: OrmaText.body.copyWith(fontSize: 15, color: worn > 0 ? OrmaColors.white : OrmaColors.grey),
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: OrmaColors.grey),
        ],
      ),
    );
  }
}
