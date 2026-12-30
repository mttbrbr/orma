import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Risposta HTTP già decodificata.
typedef NocoResponse = (int status, Object? body);

/// Trasporto HTTP sostituibile nei test.
typedef NocoTransport = Future<NocoResponse> Function(String method, Uri uri, {Object? body});

class NocoDbException implements Exception {
  const NocoDbException(this.kind, [this.detail]);
  final NocoDbErrorKind kind;
  final String? detail;
  @override
  String toString() => 'NocoDbException($kind${detail == null ? '' : ': $detail'})';
}

enum NocoDbErrorKind { unreachable, unauthorized, notFound, server }

/// Base di NocoDB (progetto).
class NocoBase {
  const NocoBase(this.id, this.title);
  final String id;
  final String title;
}

/// Client minimo per le API v2 di NocoDB, autenticato con un token API.
class NocoDbClient {
  NocoDbClient(String baseUrl, this._token, {NocoTransport? transport})
      : _root = Uri.parse(baseUrl.trim().replaceAll(RegExp(r'/+$'), '')) {
    _transport = transport ?? _http;
  }

  final Uri _root;
  final String _token;
  late final NocoTransport _transport;

  Uri _uri(String path, [Map<String, String>? query]) => _root.replace(
        path: '${_root.path}$path',
        queryParameters: query,
      );

  Future<Object?> _call(String method, String path, {Object? body, Map<String, String>? query}) async {
    final NocoResponse r;
    try {
      r = await _transport(method, _uri(path, query), body: body).timeout(const Duration(seconds: 30));
    } on NocoDbException {
      rethrow;
    } catch (e) {
      throw NocoDbException(NocoDbErrorKind.unreachable, '$e');
    }
    final (status, data) = r;
    if (status >= 200 && status < 300) return data;
    final msg = data is Map ? '${data['msg'] ?? data['message'] ?? data['error'] ?? jsonEncode(data)}' : '$data';
    throw NocoDbException(
      switch (status) {
        401 || 403 => NocoDbErrorKind.unauthorized,
        404 => NocoDbErrorKind.notFound,
        _ => NocoDbErrorKind.server,
      },
      '$method ${_uri(path).path} → $status $msg',
    );
  }

  static List<Map<String, Object?>> _list(Object? data) => [
        for (final e in (data is Map ? data['list'] : null) as List? ?? const [])
          (e as Map).cast<String, Object?>(),
      ];

  /// Basi visibili con il token (serve anche a verificare il collegamento).
  Future<List<NocoBase>> listBases() async => [
        for (final b in _list(await _call('GET', '/api/v2/meta/bases')))
          NocoBase('${b['id']}', '${b['title'] ?? b['id']}'),
      ];

  /// Id della tabella [title] nella base, o null se non c'è.
  Future<String?> findTable(String baseId, String title) async {
    for (final t in _list(await _call('GET', '/api/v2/meta/bases/$baseId/tables'))) {
      if (t['title'] == title || t['table_name'] == title) return '${t['id']}';
    }
    return null;
  }

  Future<String> createTable(String baseId, String title, List<Map<String, Object?>> columns) async {
    final data = await _call(
      'POST',
      '/api/v2/meta/bases/$baseId/tables',
      body: {'table_name': title, 'title': title, 'columns': columns},
    );
    return '${(data! as Map)['id']}';
  }

  /// Nomi delle colonne esistenti.
  Future<Set<String>> columnTitles(String tableId) async {
    final data = await _call('GET', '/api/v2/meta/tables/$tableId');
    return {
      for (final c in (data! as Map)['columns'] as List? ?? const []) '${(c as Map)['title']}',
    };
  }

  Future<void> addColumn(String tableId, Map<String, Object?> column) =>
      _call('POST', '/api/v2/meta/tables/$tableId/columns', body: column);

  /// Id del record con [field] uguale a [value], o null.
  Future<Object?> findRecordId(String tableId, String field, String value) async {
    final data = await _call(
      'GET',
      '/api/v2/tables/$tableId/records',
      query: {'where': '($field,eq,$value)', 'limit': '1', 'fields': 'Id'},
    );
    return _list(data).firstOrNull?['Id'];
  }

  Future<Object?> createRecord(String tableId, Map<String, Object?> row) async {
    final data = await _call('POST', '/api/v2/tables/$tableId/records', body: row);
    return data is Map ? data['Id'] : (data is List && data.isNotEmpty ? (data.first as Map)['Id'] : null);
  }

  /// Inserisce più righe in una sola richiesta.
  Future<void> createRecords(String tableId, List<Map<String, Object?>> rows) async {
    if (rows.isEmpty) return;
    await _call('POST', '/api/v2/tables/$tableId/records', body: rows);
  }

  /// Quante righe hanno [field] uguale a [value].
  Future<int> count(String tableId, String field, String value) async {
    final data = await _call(
      'GET',
      '/api/v2/tables/$tableId/records/count',
      query: {'where': '($field,eq,$value)'},
    );
    return ((data! as Map)['count'] as num?)?.toInt() ?? 0;
  }

  /// Id di tutte le righe con [field] uguale a [value].
  Future<List<Object>> listIds(String tableId, String field, String value) async {
    final ids = <Object>[];
    while (true) {
      final data = await _call(
        'GET',
        '/api/v2/tables/$tableId/records',
        query: {'where': '($field,eq,$value)', 'fields': 'Id', 'limit': '1000', 'offset': '${ids.length}'},
      );
      final page = _list(data);
      ids.addAll([for (final r in page) r['Id']!]);
      // NocoDB può limitare la pagina sotto 1000: conta isLastPage.
      final info = data is Map ? data['pageInfo'] : null;
      final last = info is Map ? info['isLastPage'] == true : page.isEmpty;
      if (last || page.isEmpty) return ids;
    }
  }

  /// Tutte le righe che soddisfano [where], con i soli [fields] se indicati.
  Future<List<Map<String, Object?>>> listRecords(
    String tableId, {
    String? where,
    String? sort,
    List<String>? fields,
  }) async {
    final rows = <Map<String, Object?>>[];
    while (true) {
      final data = await _call(
        'GET',
        '/api/v2/tables/$tableId/records',
        query: {
          'where': ?where,
          'sort': ?sort,
          'fields': ?fields?.join(','),
          'limit': '1000',
          'offset': '${rows.length}',
        },
      );
      final page = _list(data);
      rows.addAll(page);
      final info = data is Map ? data['pageInfo'] : null;
      if (page.isEmpty || (info is Map && info['isLastPage'] == true)) return rows;
    }
  }

  Future<void> deleteRecords(String tableId, List<Object> ids) async {
    for (var i = 0; i < ids.length; i += 100) {
      await _call(
        'DELETE',
        '/api/v2/tables/$tableId/records',
        body: [for (final id in ids.skip(i).take(100)) {'Id': id}],
      );
    }
  }

  Future<void> updateRecord(String tableId, Object id, Map<String, Object?> row) =>
      _call('PATCH', '/api/v2/tables/$tableId/records', body: {...row, 'Id': id});

  Future<NocoResponse> _http(String method, Uri uri, {Object? body}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.openUrl(method, uri);
      req.headers
        ..set('xc-token', _token)
        ..set(HttpHeaders.acceptHeader, 'application/json');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(body)));
      }
      final res = await req.close();
      final text = await res.transform(utf8.decoder).join();
      Object? decoded;
      try {
        decoded = text.isEmpty ? null : jsonDecode(text);
      } on FormatException {
        decoded = text;
      }
      return (res.statusCode, decoded);
    } finally {
      client.close(force: true);
    }
  }
}
