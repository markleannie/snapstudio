import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

QueryExecutor createDatabaseExecutor({bool inMemory = false}) => inMemory
    ? NativeDatabase.memory()
    : driftDatabase(name: 'snapstudio');
