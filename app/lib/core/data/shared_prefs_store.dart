/// Device-backed [LocalStore] implementation using `shared_preferences`.
///
/// This is the production storage used by the app on Android and iOS:
/// data survives app restarts. Tests and previews use
/// [InMemoryLocalStore] instead.
library;

import 'package:shared_preferences/shared_preferences.dart';

import 'local_store.dart';

/// A [LocalStore] persisted on-device via the `shared_preferences`
/// plugin.
class SharedPreferencesLocalStore implements LocalStore {
  SharedPreferencesLocalStore();

  /// The single [SharedPreferences] instance, loaded lazily and then
  /// cached so every call shares the same underlying store.
  Future<SharedPreferences>? _instanceFuture;

  Future<SharedPreferences> get _prefs =>
      _instanceFuture ??= SharedPreferences.getInstance();

  @override
  Future<String?> read(String key) async {
    final prefs = await _prefs;
    return prefs.getString(key);
  }

  @override
  Future<void> write(String key, String value) async {
    final prefs = await _prefs;
    await prefs.setString(key, value);
  }

  @override
  Future<void> delete(String key) async {
    final prefs = await _prefs;
    await prefs.remove(key);
  }
}
