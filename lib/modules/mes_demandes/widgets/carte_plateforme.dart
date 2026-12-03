import 'package:flutter/material.dart';

import '../../../noyau/format/texte_html.dart';
import '../modeles_mes_demandes.dart';
import '../regles_mes_demandes.dart';
import 'elements_mes_demandes.dart';

// Carte d'une plateforme : vert très clair si l'accès est actif, blanche
// bordée de gris sinon ; nom, statut, accroche, étiquettes et action.
class CartePlateforme extends StatelessWidget {
  const CartePlateforme({
    super.key,
    required this.plateforme,
    required this.statut,
    required this.surDetail,
    required this.action,
  });

  final PlateformeCnx plateforme;
  final StatutPlateforme statut;
  final VoidCallback? surDetail;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final actif = statut == StatutPlateforme.actif;
    return Material(
      color: actif ? CouleursDemandes.vertClair : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: actif ? const Color(0xFFD5EBDF) : CouleursDemandes.bordure),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: surDetail,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      plateforme.nom,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PastilleStatutPlateforme(statut),
                ],
              ),
              if (plateforme.accroche.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  plateforme.accroche,
                  style: const TextStyle(fontSize: 13, color: CouleursDemandes.secondaire),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final e in plateforme.etiquettes)
                          EtiquettePlateforme(e, surVert: actif),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  action,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PastilleStatutPlateforme extends StatelessWidget {
  const PastilleStatutPlateforme(this.statut, {super.key});

  final StatutPlateforme statut;

  @override
  Widget build(BuildContext context) => PastilleDemande(
    statut.libelle,
    ton: statut == StatutPlateforme.actif ? TonPastille.vertPlein : TonPastille.neutre,
  );
}

class EtiquettePlateforme extends StatelessWidget {
  const EtiquettePlateforme(this.texte, {super.key, this.surVert = false});

  final String texte;
  final bool surVert;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: surVert ? Colors.white : CouleursDemandes.gris,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(texte, style: const TextStyle(fontSize: 11.5, color: CouleursDemandes.secondaire)),
  );
}

// Détail d'une plateforme en feuille : accroche avec abréviation, description,
// caractéristiques, et l'action en bas.
class DetailPlateforme extends StatelessWidget {
  const DetailPlateforme({
    super.key,
    required this.plateforme,
    required this.statut,
    required this.action,
    required this.avecAction,
  });

  final PlateformeCnx plateforme;
  final StatutPlateforme statut;
  final Widget action;
  final bool avecAction;

  @override
  Widget build(BuildContext context) {
    final description = texteSansHtml(plateforme.description);
    const corps = TextStyle(fontSize: 14.5, height: 1.6, color: Color(0xFF3B4256));
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, defilement) => Column(
        children: [
          Expanded(
            child: ListView(
              controller: defilement,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              children: [
                Row(
                  children: [
                    const Text('PLATEFORME DIGITALE', style: styleTitreSectionDemandes),
                    const SizedBox(width: 10),
                    PastilleStatutPlateforme(statut),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Fermer',
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(backgroundColor: CouleursDemandes.gris),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  plateforme.nom,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                if (plateforme.accroche.isNotEmpty) ...[
                  Text(
                    ajouterAbreviation(plateforme.accroche, plateforme.abreviation),
                    style: corps,
                  ),
                  const SizedBox(height: 12),
                ],
                if (description.isNotEmpty) ...[
                  Text(description, style: corps.copyWith(fontSize: 14)),
                  const SizedBox(height: 18),
                ],
                if (plateforme.etiquettes.isNotEmpty) ...[
                  const Text('CARACTÉRISTIQUES', style: styleTitreSectionDemandes),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final e in plateforme.etiquettes) EtiquettePlateforme(e)],
                  ),
                ],
              ],
            ),
          ),
          if (avecAction)
            SafeArea(
              top: false,
              child: Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: action),
            ),
        ],
      ),
    );
  }
}
