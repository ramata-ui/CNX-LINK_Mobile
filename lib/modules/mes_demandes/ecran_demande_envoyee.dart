import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../composants/linky.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/theme/couleurs.dart';
import '../support/regles_support.dart';
import 'widgets/elements_mes_demandes.dart';

// Demande d'offre envoyée (maquette « 39 ») : Linky dans ses cercles, le
// résumé de la demande, « Voir la requête » (la requête créée) et « Terminé ». Pas d'annulation ici : le site ne l'a pas après l'envoi.
class EcranDemandeEnvoyee extends StatelessWidget {
  const EcranDemandeEnvoyee({
    super.key,
    required this.offre,
    required this.domaine,
    required this.priorite,
    this.idRequete,
  });

  final String offre;
  final String domaine;
  final String priorite;

  // Requête créée ; sans elle, « Voir la requête » ouvre l'onglet « Soumises ».
  final int? idRequete;

  @override
  Widget build(BuildContext context) {
    void fermer() => Navigator.of(context).pop();
    return Scaffold(
      backgroundColor: Colors.white,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: CouleursDemandes.halo),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    BoutonCarreDemandes(
                      icone: Icons.arrow_back_rounded,
                      libelle: 'Retour',
                      surAppui: fermer,
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Mes demandes',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const Spacer(),
                const _LinkyCercles(),
                const SizedBox(height: 26),
                const Text(
                  'Demande envoyée !',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    "L'équipe CNX l'étudie. Elle apparaît dans « Vos offres en cours » et dans vos requêtes.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.5,
                      color: CouleursDemandes.secondaire,
                    ),
                  ),
                ),
                const Spacer(),
                _Resume(offre: offre, details: '$domaine · Priorité ${priorite.toLowerCase()}'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed: () {
                            final routeur = GoRouter.of(context);
                            fermer();
                            routeur.push(
                              idRequete == null
                                  ? Routes.versRequetes(onglet: OngletRequetes.soumises.name)
                                  : Routes.versConversation(idRequete!),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: CouleursCnx.texte,
                            side: const BorderSide(color: CouleursDemandes.bordure),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                          child: const Text('Voir la requête'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: fermer,
                          style: FilledButton.styleFrom(
                            backgroundColor: CouleursCnx.primaire,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                          child: const Text('Terminé'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkyCercles extends StatelessWidget {
  const _LinkyCercles();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 210,
        height: 210,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFD5EBDF)),
        ),
        child: Container(
          width: 150,
          height: 150,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: CouleursDemandes.vertClair,
            shape: BoxShape.circle,
          ),
          child: const ImageLinky(
            ExpressionLinky.content,
            taille: 120,
            description: 'Linky lève le pouce',
          ),
        ),
      ),
    );
  }
}

class _Resume extends StatelessWidget {
  const _Resume({required this.offre, required this.details});

  final String offre;
  final String details;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: CouleursDemandes.gris,
        border: Border.all(color: CouleursDemandes.bordure),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(offre, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(details, style: const TextStyle(fontSize: 12.5, color: CouleursDemandes.secondaire)),
        ],
      ),
    );
  }
}
