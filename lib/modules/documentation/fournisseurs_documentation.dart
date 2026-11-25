import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import 'contenu_documentation.dart';
import 'regles_documentation.dart';

// Modules du centre d'aide réduits aux points que l'utilisateur connecté voit
// dans l'application, comme useModulesDocumentation sur le site web.
final modulesDocumentationProvider = Provider<List<ModuleDocumentation>>((ref) {
  final utilisateur = ref.watch(utilisateurConnecteProvider).value;
  if (utilisateur == null) return const [];
  return filtrerParDroits(modulesDocumentation, utilisateur.peut, utilisateur.aLaPermission);
});
