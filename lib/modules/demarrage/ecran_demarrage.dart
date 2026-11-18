import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/marque_landing.dart';
import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/session.dart';

// Écran de démarrage, affiché pendant la lecture de la session, aux couleurs de
// la landing : fond vert profond et ses vagues, sphère de l'Intelligence
// Convergente avec le symbole CNX qui tourne dans son cœur blanc, logo CNX 4.0.
// Connecté : le routeur part vers le tableau de bord.
// Déconnecté : présentation à la première ouverture, sinon connexion.
class EcranDemarrage extends ConsumerStatefulWidget {
  const EcranDemarrage({super.key});

  @override
  ConsumerState<EcranDemarrage> createState() => _EcranDemarrageState();
}

class _EcranDemarrageState extends ConsumerState<EcranDemarrage>
    with SingleTickerProviderStateMixin {
  // Un tour complet (360°) en 0,6 seconde, qui accélère puis ralentit.
  late final AnimationController _rotation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..repeat();
  late final Animation<double> _tour = CurvedAnimation(
    parent: _rotation,
    curve: Curves.easeInOutSine,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _continuerSiDeconnecte(ref.read(sessionProvider)),
    );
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

    final ecran = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: CouleursMarque.vertProfond,
      body: FondMarque(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SphereIntelligence(
                    taille: (ecran.width * 0.86)
                        .clamp(0, ecran.height * 0.5)
                        .clamp(0, 420)
                        .toDouble(),
                    coeur: RotationTransition(
                      turns: _tour,
                      child: Image.asset('assets/images/logo_icone.png', semanticLabel: 'CNX Link'),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: Image.asset(
                  'assets/images/logo_cnx_4_0_clair.png',
                  height: 40,
                  semanticLabel: 'CNX 4.0',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
