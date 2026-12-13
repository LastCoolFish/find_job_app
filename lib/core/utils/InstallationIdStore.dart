import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

class InstallationIdStore {
  InstallationIdStore(this._storage);

  static const _key = 'installation_id';
  final FlutterSecureStorage _storage;
  Future<String>? _loading;

  /// Returns the same ID for this app installation across sessions.
  Future<String> getOrCreate() => _loading ??= _loadOrCreate();

  Future<String> _loadOrCreate() async {
    // Let callers share the same read and write while initialization is pending.
    try {
      final stored = await _storage.read(key: _key);
      if (stored != null && stored.isNotEmpty) return stored;

      final id = const Uuid().v4();
      await _storage.write(key: _key, value: id);
      return id;
    } finally {
      _loading = null;
    }
  }
}
