import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'modules/linky/bulle_linky.dart';
import 'modules/visite_guidee/hote_visites_guidees.dart';
import 'noyau/navigation/routeur.dart';
import 'noyau/push/service_push.dart';
import 'noyau/theme/theme.dart';

// Racine de l'application CNX Link : thème CNX, langue française et routeur.
class ApplicationCnx extends ConsumerWidget {
  const ApplicationCnx({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Notifications push : démarrées à la connexion, arrêtées à la déconnexion.
    ref.watch(pushAutomatiqueProvider);
    return MaterialApp.router(
      title: 'CNX Link',
      debugShowCheckedModeBanner: false,
      theme: ThemeCnx.clair,
      routerConfig: ref.watch(routeurProvider),
      // Bulle flottante de Linky et visites guidées, au-dessus de toutes les pages.
      // Les textes ne grossissent pas au-delà de leur taille prévue, même si le
      // téléphone est réglé en grande police : les écrans restent lisibles et aérés.
      builder: (context, enfant) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1,
        child: Stack(
          children: [
            enfant ?? const SizedBox.shrink(),
            const BulleLinky(),
            const Positioned.fill(child: HoteVisitesGuidees()),
          ],
        ),
      ),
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
