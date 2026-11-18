import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Bloc blanc arrondi des onglets de la fiche, avec un intitulé facultatif en petites capitales.
class BlocFiche extends StatelessWidget {
  const BlocFiche({super.key, this.intitule, required this.enfant});

  final String? intitule;
  final Widget enfant;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDEFF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (intitule != null) ...[
            Text(
              intitule!.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: Color(0xFF4B5563),
              ),
            ),
            const SizedBox(height: 12),
          ],
          enfant,
        ],
      ),
    );
  }
}

// Liste défilante commune aux onglets, avec rechargement en tirant vers le bas.
class ListeOnglet extends StatelessWidget {
  const ListeOnglet({super.key, required this.enfants, required this.surRechargement});

  final List<Widget> enfants;
  final Future<void> Function() surRechargement;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: surRechargement,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        itemCount: enfants.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, index) => enfants[index],
      ),
    );
  }
}

// Point de couleur et libellé d'état (« En cours », « Terminé »…).
class EtatColore extends StatelessWidget {
  const EtatColore({super.key, required this.libelle, required this.couleur});

  final String libelle;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Text(
      libelle,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: couleur),
    );
  }
}
