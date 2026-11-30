import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_environment.dart';
import '../../core/utils/app_logger.dart';
import '../../data/remote/supabase_client.dart';
import '../app.dart';
import 'providers.dart';

/// Initializes core services and boots the [FlatMaatesApp].
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = EnvConfig.fromDartDefine();
  AppLogger.info(
    'Bootstrapping FlatMaates (${config.environment.name})',
    name: 'Bootstrap',
  );

  await SupabaseService.initialize(config);

  runApp(
    ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(config),
      ],
      child: const FlatMaatesApp(),
    ),
  );
}
