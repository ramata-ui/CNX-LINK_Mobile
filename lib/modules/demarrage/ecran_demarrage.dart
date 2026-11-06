import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/session.dart';

// Écran de démarrage, affiché pendant la lecture de la session : fond blanc et
// symbole CNX qui tourne au centre.
// Connecté : le routeur part vers le tableau de bord.
// Déconnecté : présentation à la première ouverture, sinon connexion.
class EcranDemarrage extends ConsumerStatefulWidget {
  const EcranDemarrage({super.key});

  @override
  ConsumerState<EcranDemarrage> createState() => _EcranDemarrageState();
}

class _EcranDemarrageState extends ConsumerState<EcranDemarrage> with SingleTickerProviderStateMixin {
  // Un tour complet (360°) en 0,6 seconde, qui accélère puis ralentit.
  late final AnimationController _rotation = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..repeat();
  late final Animation<double> _tour = CurvedAnimation(parent: _rotation, curve: Curves.easeInOutSine);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _continuerSiDeconnecte(ref.read(sessionProvider)));
  }

  @override
  void dispose() {
    _rotation.dispose();
    super.dispose();
  }

  Future<void> _continuerSiDeconnecte(EtatSession etat) async {
    if (etat != EtatSession.deconnectee) return;
    final presentationVue = await ref.read(preferencesLocalesProvider).presentationVue();
    if (!mounted) return;
    context.go(presentationVue ? Routes.connexion : Routes.presentation);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionProvider, (_, etat) => _continuerSiDeconnecte(etat));

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: RotationTransition(
          turns: _tour,
          child: Image.asset('assets/images/logo_icone.png', width: 120, height: 120, semanticLabel: 'CNX Link'),
        ),
      ),
    );
  }
}
