import 'package:flutter/material.dart';
import 'package:nhost_flutter_graphql/nhost_flutter_graphql.dart';

import 'app.dart';
import 'services/app_bootstrap.dart';
import 'services/nhost_client.dart';
import 'services/nhost_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final mode = await bootstrapApp();
  debugLogMode(mode);

  final app = Rt54App(mode: mode);

  // Di mode Nhost, seluruh subtree butuh provider auth + GraphQL.
  if (mode.isNhost) {
    final client = Nhost.instance.app;
    runApp(
      NhostAuthProvider(
        auth: client.auth,
        child: NhostGraphQLProvider(nhostClient: client, child: app),
      ),
    );
    return;
  }

  runApp(app);
}
