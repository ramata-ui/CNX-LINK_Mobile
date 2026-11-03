import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/session.dart';
import '../../noyau/theme/couleurs.dart';
import 'motif_cnx.dart';

// Écran de démarrage (maquette « Écran de démarrage »), affiché pendant la lecture de la session.
// Connecté : le routeur part vers le tableau de bord.
// Déconnecté : présentation à la première ouverture, sinon connexion.
class EcranDemarrage extends ConsumerStatefulWidget {
  const EcranDemarrage({super.key});

  @override
  ConsumerState<EcranDemarrage> createState() => _EcranDemarrageState();
}

class _EcranDemarrageState extends ConsumerState<EcranDemarrage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _continuerSiDeconnecte(ref.read(sessionProvider)));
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
      backgroundColor: CouleursCnx.primaireFonce,
      body: Stack(
        // Le contenu occupe tout l'écran, sinon il se cale en haut à gauche.
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: MotifCnx()),
          SafeArea(
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 300,
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 44, offset: Offset(0, 18))],
                  ),
                  child: Image.asset('assets/images/logo_horizontal.png'),
                ),
                const SizedBox(height: 22),
                const Text(
                  'One Stop Link intelligent',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 36),
                  child: Text(
                    "CNX 4.0 · Building Tomorrow's Capabilities",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFE2F0E9), fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
