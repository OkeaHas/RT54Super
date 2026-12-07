import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:nhost_dart/nhost_dart.dart';

import 'nhost_config.dart';

/// Pegangan tunggal klien Nhost + GraphQL — dibangun sekali di `bootstrapApp`.
///
/// `Nhost.app` → NhostClient (auth / storage / functions)
/// `Nhost.gql` → GraphQLClient (Hasura, sudah membawa bearer token dari auth)
class Nhost {
  Nhost._(this.app) : gql = createNhostGraphQLClient(app);

  final NhostClient app;
  final GraphQLClient gql;

  static Nhost? _singleton;

  static Nhost get instance {
    final s = _singleton;
    if (s == null) {
      throw StateError('Nhost belum di-inisialisasi. Panggil bootstrapApp() dulu.');
    }
    return s;
  }

  static bool get isInitialized => _singleton != null;

  /// Bangun klien. [store] menentukan persistensi sesi antar-restart.
  static Nhost init(AuthStore store) {
    final instance = Nhost._(
      NhostClient(
        subdomain: Subdomain(subdomain: kSubdomain, region: kRegion),
        authStore: store,
      ),
    );
    _singleton = instance;
    return instance;
  }

  static void dispose() {
    _singleton?.app.close();
    _singleton = null;
  }

  NhostAuthClient get auth => app.auth;
  NhostStorageClient get storage => app.storage;
}
