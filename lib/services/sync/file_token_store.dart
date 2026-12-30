import 'dart:io';

import 'nocodb_controller.dart';

/// Token su PC: un file leggibile solo dall'utente. Molti desktop (per
/// esempio Hyprland) non hanno un portachiavi attivo.
class FileTokenStore implements TokenStore {
  FileTokenStore(String path) : _file = File(path);

  final File _file;

  @override
  Future<String?> read() async => await _file.exists() ? (await _file.readAsString()).trim() : null;

  @override
  Future<void> write(String? token) async {
    if (await _file.exists()) await _file.delete();
    if (token == null) return;
    // Prima i permessi, poi il contenuto.
    await _file.create(recursive: true);
    final r = await Process.run('chmod', ['600', _file.path]);
    if (r.exitCode != 0) throw FileSystemException('chmod', _file.path);
    await _file.writeAsString(token, flush: true);
  }
}
