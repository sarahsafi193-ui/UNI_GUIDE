import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app.dart';
import 'core/data/mock_db.dart';
import 'core/data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;
  final db = await MockDb.load();
  runApp(ProviderScope(overrides: [mockDbProvider.overrideWithValue(db)], child: const UniGuideApp()));
}
