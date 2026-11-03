import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'noyau/navigation/routeur.dart';
import 'noyau/theme/theme.dart';

// Racine de l'application CNX Link : thème CNX, langue française et routeur.
class ApplicationCnx extends ConsumerWidget {
  const ApplicationCnx({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'CNX Link',
      debugShowCheckedModeBanner: false,
      theme: ThemeCnx.clair,
      routerConfig: ref.watch(routeurProvider),
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
