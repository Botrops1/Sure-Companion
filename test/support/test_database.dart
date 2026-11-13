import 'package:drift/native.dart';
import 'package:sure_companion/data/db/app_database.dart';
import 'package:sure_companion/data/db/database_holder.dart';

/// A throw-away database in memory (not encrypted: the encryption itself is
/// tested in test/data/database_opener_test.dart).
DatabaseHolder memoryHolder() =>
    DatabaseHolder.of(AppDatabase(NativeDatabase.memory()));
