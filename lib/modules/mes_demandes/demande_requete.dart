import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../noyau/navigation/routes.dart';
import '../support/depot_support.dart';
import '../support/modeles_support.dart';
import 'depot_mes_demandes.dart';

// Ouvre le formulaire complet de nouvelle requête, pré-rempli ; au retour, le
// catalogue et les demandes sont relus.
Future<void> demander(BuildContext context, WidgetRef ref, PreRemplissageRequete demande) async {
  await context.push(Routes.nouvelleRequete, extra: demande);
  ref.invalidate(catalogueCapacitesProvider);
  ref.invalidate(requetesProvider);
}
