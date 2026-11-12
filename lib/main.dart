import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'application.dart';
import 'noyau/push/service_push.dart';

// Point d'entrée : prépare les formats de date français et Firebase (notifications
// push) puis lance l'application. ProviderScope rend les fournisseurs Riverpod accessibles partout.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  await initialiserFirebase();
  runApp(const ProviderScope(child: ApplicationCnx()));
}
