import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'core/data/app_database.dart';
import 'core/state/studio_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();
  final state = StudioState(database);
  await state.load();
  runApp(
    ChangeNotifierProvider.value(value: state, child: const SnapStudioApp()),
  );
}
