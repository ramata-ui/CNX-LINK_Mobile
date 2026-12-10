import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../contenu_visites.dart';
import '../regles_visite.dart';

// Fenêtre d'arrivée, comme celle du site : bienvenue (avec les points forts
// ouverts au rôle), nouveautés, ou reprise d'une visite interrompue.
class DialogueAccueilVisite extends StatelessWidget {
  const DialogueAccueilVisite({
    super.key,
    required this.decision,
    required this.prenom,
    required this.nombreEtapes,
    required this.peut,
    required this.surReponse,
  });

  final DecisionAccueil decision;
  final String prenom;
  final int nombreEtapes;
  final bool Function(String privilege) peut;
  final ValueChanged<bool> surReponse;

  @override
  Widget build(BuildContext context) {
    final textes = _Textes.de(decision, prenom, nombreEtapes);
    final points = decision.nature == NatureAccueil.bienvenue
        ? pointsFortsAccueil.where((p) => peut(p.privilege)).toList()
        : const <PointFort>[];

    return ColoredBox(
      color: const Color(0x99111928),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Material(
              color: CouleursCnx.surface,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Titres(textes: textes),
                    for (final point in points) _LignePointFort(point: point),
                    const SizedBox(height: 14),
                    // Sur une seule ligne : le texte rétrécit si l'écran est étroit.
                    _UneLigne(
                      'Visite de votre espace · $nombreEtapes étapes · '
                      'environ ${minutesVisite(nombreEtapes)} min',
                      style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
                    ),
                    const SizedBox(height: 14),
                    _Actions(textes: textes, surReponse: surReponse),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Textes {
  const _Textes(this.surtitre, this.titre, this.chapeau, this.principal, this.secondaire);

  final String surtitre;
  final String titre;
  final String chapeau;
  final String principal;
  final String secondaire;

  factory _Textes.de(DecisionAccueil decision, String prenom, int nombreEtapes) {
    switch (decision.nature) {
      case NatureAccueil.reprise:
        final etape = decision.etape.clamp(0, nombreEtapes - 1) + 1;
        return _Textes(
          'Visite en cours',
          'Reprendre où vous en étiez ?',
          'Votre visite s’est arrêtée à l’étape $etape sur $nombreEtapes. '
              'Il ne reste que quelques instants pour en faire le tour.',
          'Reprendre',
          'Plus tard',
        );
      case NatureAccueil.nouveautes:
        return const _Textes(
          'Nouveautés',
          'Votre espace a évolué',
          'De nouveaux modules et de nouvelles fonctionnalités sont arrivés. '
              'Une courte visite vous les présente.',
          'Démarrer',
          'Explorer',
        );
      case NatureAccueil.bienvenue:
        return _Textes(
          'Bienvenue',
          prenom.isEmpty ? 'Bienvenue sur CNX-LINK' : 'Bonjour $prenom, bienvenue sur CNX-LINK',
          'L’espace qui réunit votre entreprise et l’équipe CNX 4.0 : '
              'vos affaires, vos échanges et vos documents, au même endroit.',
          'Démarrer',
          'Explorer',
        );
    }
  }
}

class _Titres extends StatelessWidget {
  const _Titres({required this.textes});

  final _Textes textes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          textes.surtitre.toUpperCase(),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: CouleursCnx.primaire,
          ),
        ),
        const SizedBox(height: 8),
        _UneLigne(
          textes.titre,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: CouleursCnx.texte,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          textes.chapeau,
          style: const TextStyle(fontSize: 14, height: 1.5, color: CouleursCnx.texteCorps),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _LignePointFort extends StatelessWidget {
  const _LignePointFort({required this.point});

  final PointFort point;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: CouleursCnx.primaireClair,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(point.icone, size: 18, color: CouleursCnx.primaire),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  point.titre,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                Text(
                  point.texte,
                  style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.textes, required this.surReponse});

  final _Textes textes;
  final ValueChanged<bool> surReponse;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextButton(
            onPressed: () => surReponse(false),
            style: TextButton.styleFrom(
              foregroundColor: CouleursCnx.texteSecondaire,
              minimumSize: const Size(0, 46),
              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            child: Text(textes.secondaire, textAlign: TextAlign.center),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton(
            onPressed: () => surReponse(true),
            style: FilledButton.styleFrom(
              backgroundColor: CouleursCnx.primaire,
              minimumSize: const Size(0, 46),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            child: Text(textes.principal, textAlign: TextAlign.center),
          ),
        ),
      ],
    );
  }
}

// Texte gardé sur une ligne : il rétrécit plutôt que de passer à la ligne.
class _UneLigne extends StatelessWidget {
  const _UneLigne(this.texte, {required this.style});

  final String texte;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(texte, maxLines: 1, softWrap: false, style: style),
    );
  }
}
