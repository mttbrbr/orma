import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/sync/nocodb_client.dart';
import '../../services/sync/nocodb_controller.dart';

String nocoErrorText(AppLocalizations l, NocoDbErrorKind k) => switch (k) {
      NocoDbErrorKind.unreachable => l.nocoUnreachable,
      NocoDbErrorKind.unauthorized => l.nocoUnauthorized,
      NocoDbErrorKind.notFound => l.nocoNotFound,
      NocoDbErrorKind.server => l.nocoServerError,
    };

String nocoProgressText(AppLocalizations l, NocoDbState s) => switch (s.progress) {
      (final done, final total) => l.nocoPcProgress(done + 1, total),
      null => l.nocoSyncing,
    };

/// Riga delle impostazioni: stato della sincronizzazione.
class NocoDbSettingsRow extends ConsumerWidget {
  const NocoDbSettingsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(nocoDbProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final text = !s.config.configured
        ? (ref.watch(viewerModeProvider) ? l.nocoPcHint : l.nocoHint)
        : s.error != null
            ? nocoErrorText(l, s.error!)
            : s.lastSync == null
                ? l.nocoConnectedTo(s.config.baseTitle)
                : l.nocoLastSync(Fmt.timeOfDay(s.lastSync!, locale), Fmt.date(s.lastSync!, locale));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => unawaited(
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NocoDbScreen())),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: OrmaText.body.copyWith(
                fontSize: 15,
                color: s.error != null ? OrmaColors.white : OrmaColors.grey,
              ),
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: OrmaColors.grey),
        ],
      ),
    );
  }
}

/// Collegamento al proprio NocoDB: indirizzo, token API, base, tabella.
class NocoDbScreen extends ConsumerStatefulWidget {
  const NocoDbScreen({super.key});

  @override
  ConsumerState<NocoDbScreen> createState() => _NocoDbScreenState();
}

class _NocoDbScreenState extends ConsumerState<NocoDbScreen> {
  late final _url = TextEditingController(text: ref.read(nocoDbProvider).config.url);
  final _token = TextEditingController();
  late final TextEditingController _table;
  List<NocoBase>? _bases;
  NocoBase? _base;
  bool _busy = false;
  String? _error;
  /// Sul PC si scarica, sul telefono si invia: cambiano i testi.
  late final bool _pc = ref.read(viewerModeProvider);
  late bool _editing = !ref.read(nocoDbProvider).config.configured;

  @override
  void initState() {
    super.initState();
    // Creato subito: il campo compare solo dopo la verifica, ma dispose lo
    // chiude comunque.
    _table = TextEditingController(text: ref.read(nocoDbProvider).config.table);
  }

  @override
  void dispose() {
    _url.dispose();
    _token.dispose();
    _table.dispose();
    super.dispose();
  }

  Future<void> _probe() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _bases = null;
      _base = null;
    });
    try {
      final bases = await ref.read(nocoDbProvider.notifier).probe(_url.text, _token.text.trim());
      if (!mounted) return;
      setState(() {
        _bases = bases;
        _base = bases.length == 1 ? bases.first : null;
        if (bases.isEmpty) _error = l.nocoNoBases;
      });
    } on NocoDbException catch (e) {
      if (mounted) setState(() => _error = nocoErrorText(l, e.kind));
    } on FormatException {
      if (mounted) setState(() => _error = l.nocoUnreachable);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final c = ref.read(nocoDbProvider.notifier);
    await c.save(url: _url.text, token: _token.text.trim(), base: _base!, table: _table.text);
    if (!mounted) return;
    setState(() => _editing = false);
    unawaited(c.syncNow());
  }

  InputDecoration _deco(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: OrmaText.body.copyWith(color: OrmaColors.greyDark),
        labelStyle: OrmaText.body.copyWith(color: OrmaColors.grey),
        floatingLabelStyle: OrmaText.label.copyWith(color: OrmaColors.grey),
        enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: OrmaColors.greyDark)),
        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: OrmaColors.white, width: 2)),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(nocoDbProvider);
    final grey = OrmaText.body.copyWith(fontSize: 15, color: OrmaColors.grey);

    return Scaffold(
      appBar: AppBar(title: const Text('NOCODB')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(_pc ? l.nocoPcIntro : l.nocoIntro, style: grey),
          const SizedBox(height: 20),
          if (!_editing && s.config.configured) ..._status(l, s, grey) else ..._form(l, grey),
        ],
      ),
    );
  }

  List<Widget> _status(AppLocalizations l, NocoDbState s, TextStyle grey) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final label = OrmaText.label.copyWith(color: OrmaColors.grey);
    final value = OrmaText.label.copyWith(fontSize: 18, color: OrmaColors.white);
    return [
      Text(l.nocoServer, style: label),
      Text(s.config.url, style: value),
      const SizedBox(height: 12),
      Text(l.nocoBaseTable, style: label),
      Text('${s.config.baseTitle} / ${s.config.table}', style: value),
      const SizedBox(height: 12),
      Text(
        s.syncing
            ? nocoProgressText(l, s)
            : s.error != null
                ? nocoErrorText(l, s.error!)
                : s.lastSync == null
                    ? l.nocoNeverSynced
                    : l.nocoLastSync(Fmt.timeOfDay(s.lastSync!, locale), Fmt.date(s.lastSync!, locale)),
        style: s.error != null ? OrmaText.body.copyWith(color: OrmaColors.white) : grey,
      ),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: s.syncing ? null : () => unawaited(ref.read(nocoDbProvider.notifier).syncNow()),
          child: Text(_pc ? l.nocoPcSyncNow : l.nocoSyncNow),
        ),
      ),
      const Divider(height: 32),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.nocoAuto, style: OrmaText.label.copyWith(fontSize: 18)),
        subtitle: Text(_pc ? l.nocoPcAutoHint : l.nocoAutoHint, style: grey),
        value: s.config.auto,
        onChanged: (v) => unawaited(ref.read(nocoDbProvider.notifier).setAuto(v)),
      ),
      const Divider(height: 32),
      Row(
        children: [
          TextButton(
            onPressed: () => setState(() => _editing = true),
            child: Text(l.nocoChange),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () async {
              await ref.read(nocoDbProvider.notifier).disconnect();
              if (mounted) setState(() => _editing = true);
            },
            child: Text(l.nocoDisconnect),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text(_pc ? l.nocoPcDisconnectHint : l.nocoDisconnectHint, style: grey),
    ];
  }

  List<Widget> _form(AppLocalizations l, TextStyle grey) => [
        TextField(
          controller: _url,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: _deco(l.nocoUrl, hint: 'https://nocodb.example.com'),
          onChanged: (_) => setState(() => _bases = null),
        ),
        if (_url.text.trim().toLowerCase().startsWith('http://')) ...[
          const SizedBox(height: 6),
          Text(l.nocoInsecure, style: OrmaText.body.copyWith(fontSize: 15, color: OrmaColors.white)),
        ],
        const SizedBox(height: 8),
        TextField(
          controller: _token,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: _deco(l.nocoToken),
          onChanged: (_) => setState(() => _bases = null),
        ),
        const SizedBox(height: 6),
        Text(_pc ? l.nocoPcTokenHint : l.nocoTokenHint, style: grey),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: _busy || _url.text.trim().isEmpty || _token.text.trim().isEmpty ? null : _probe,
            child: Text(_busy ? l.nocoChecking : l.nocoCheck),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: OrmaText.body.copyWith(color: OrmaColors.white)),
        ],
        if (_bases != null && _bases!.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l.nocoChooseBase, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
          for (final b in _bases!)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(b.title, style: OrmaText.label.copyWith(fontSize: 18)),
              trailing: Icon(
                b.id == _base?.id ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: OrmaColors.white,
              ),
              onTap: () => setState(() => _base = b),
            ),
          const SizedBox(height: 8),
          TextField(controller: _table, decoration: _deco(l.nocoTable)),
          const SizedBox(height: 6),
          Text(_pc ? l.nocoPcTableHint : l.nocoTableHint, style: grey),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _base == null ? null : _save,
              child: Text(_pc ? l.nocoPcSave : l.nocoSave),
            ),
          ),
        ],
      ];
}
