import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/session.dart';
import 'widgets/signature_cnx.dart';

// Écran de démarrage, comme celui de WhatsApp : fond blanc, logo CNX Link fixe
// au centre et « from CNX 4.0 » en bas. Le logo est à la même place et à la même
// taille que sur l'écran système d'Android : on ne voit aucun saut entre les deux.
// Connecté : le routeur part vers le tableau de bord.
// Déconnecté : présentation à la première ouverture, sinon connexion.
class EcranDemarrage extends ConsumerStatefulWidget {
  const EcranDemarrage({super.key});

  // Taille du logo, identique à celle des écrans système (launch_background, icone_demarrage).
  static const tailleLogo = 96.0;

  @override
  ConsumerState<EcranDemarrage> createState() => _EcranDemarrageState();
}

class _EcranDemarrageState extends ConsumerState<EcranDemarrage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _continuerSiDeconnecte(ref.read(sessionProvider)),
    );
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            Center(
              child: Image.asset(
                'assets/images/logo_icone.png',
                width: EcranDemarrage.tailleLogo,
                height: EcranDemarrage.tailleLogo,
                semanticLabel: 'CNX Link',
              ),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                child: Padding(padding: EdgeInsets.only(bottom: 28), child: SignatureCnx()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
