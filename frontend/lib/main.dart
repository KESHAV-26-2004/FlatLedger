import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flatledger/app/app.dart';
import 'package:flatledger/firebase_options.dart';
import 'package:flatledger/services/api_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ProviderScope(
      retry: (retryCount, error) {
        if (error is ApiException &&
            ((error.statusCode >= 400 && error.statusCode < 500) ||
                error.code == 'SERVER_UNAVAILABLE' ||
                error.code == 'MAINTENANCE_READ_ONLY')) {
          return null;
        }
        return ProviderContainer.defaultRetry(
          retryCount,
          error,
          maxRetries: 3,
        );
      },
      child: const FlatLedgerApp(),
    ),
  );
}
