import 'package:drift/drift.dart';

import 'database_executor_native.dart'
    if (dart.library.html) 'database_executor_web.dart' as implementation;

QueryExecutor createDatabaseExecutor({bool inMemory = false}) =>
    implementation.createDatabaseExecutor(inMemory: inMemory);
