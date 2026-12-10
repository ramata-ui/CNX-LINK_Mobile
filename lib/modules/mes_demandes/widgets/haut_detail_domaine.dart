import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_mes_demandes.dart';
import 'elements_mes_demandes.dart';

// Haut du détail d'un domaine (maquette « 37 ») : bloc vert très clair arrondi
// en bas, avec retour, statut, icône, nom, sous-titre, puis Projets, Support
// et Référent dans des cases blanches. « S'engager ? » s'ajoute si le compte
// peut s'engager sur un domaine où il ne l'est pas encore.
class HautDetailDomaine extends StatelessWidget {
  const HautDetailDomaine({
    super.key,
    required this.domaine,
    required this.surRetour,
    this.surEngager,
    this.surExpliquer,
  });

  final DomaineCapacite domaine;
  final VoidCallback surRetour;
  final VoidCallback? surEngager;
  final VoidCallback? surExpliquer;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CouleursDemandes.vertClair,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BoutonCarreDemandes(
                    icone: Icons.arrow_back_rounded,
                    libelle: 'Retour',
                    surAppui: surRetour,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Domaine',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                  ),
                  domaine.estEngage
                      ? const PastilleDemande('Engagé', ton: TonPastille.vertPlein)
                      : const PastilleDemande('Non engagé'),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  IconeDomaine(domaine: domaine, taille: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          domaine.nom,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                        ),
                        if (domaine.sousTitre.isNotEmpty)
                          Text(
                            domaine.sousTitre,
                            style: const TextStyle(
                              fontSize: 13,
                              color: CouleursDemandes.secondaire,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Chiffre(
                      libelle: 'Projets',
                      valeur: domaine.nombreProjets == 0 ? '—' : '${domaine.nombreProjets}',
                    ),
                    const SizedBox(width: 8),
                    _Chiffre(
                      libelle: 'Support',
                      valeur: domaine.nombreRequetes == 0 ? '—' : '${domaine.nombreRequetes}',
                    ),
                    const SizedBox(width: 8),
                    _Chiffre(
                      libelle: 'Référent',
                      valeur: domaine.nomReferent.isEmpty ? 'Non désigné' : domaine.nomReferent,
                      flex: 16,
                      petit: true,
                    ),
                  ],
                ),
              ),
              if (surEngager != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    FilledButton(
                      onPressed: surEngager,
                      style: FilledButton.styleFrom(
                        backgroundColor: CouleursCnx.primaire,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text("S'engager ?"),
                    ),
                    IconButton(
                      tooltip: "Plus d'informations",
                      onPressed: surExpliquer,
                      icon: const Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: CouleursDemandes.secondaire,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Chiffre extends StatelessWidget {
  const _Chiffre({required this.libelle, required this.valeur, this.flex = 10, this.petit = false});

  final String libelle;
  final String valeur;
  final int flex;
  final bool petit;

  @override
  Widget build(BuildContext context) => Expanded(
    flex: flex,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFD5EBDF)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(libelle, style: const TextStyle(fontSize: 11.5, color: CouleursDemandes.secondaire)),
          const SizedBox(height: 2),
          Text(
            valeur,
            style: TextStyle(fontSize: petit ? 15 : 20, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}
