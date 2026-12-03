import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/messages.dart';
import '../../../noyau/api/resultat.dart';
import '../../../noyau/configuration/environnement.dart';
import '../../../noyau/navigation/ouverture_liens.dart';
import '../../../noyau/session/privileges.dart';
import '../../../noyau/session/utilisateur.dart';
import '../../../noyau/theme/couleurs.dart';
import '../demande_requete.dart';
import '../depot_mes_demandes.dart';
import '../modeles_mes_demandes.dart';
import '../regles_mes_demandes.dart';
import 'elements_mes_demandes.dart';

// Action d'une plateforme : ouvrir CNX ONE, ou demande d'accès pré-remplie.
// Un accès déjà actif sans ouverture native n'a pas de bouton : la pastille suffit.
class ActionPlateforme extends ConsumerStatefulWidget {
  const ActionPlateforme({
    super.key,
    required this.plateforme,
    required this.statut,
    required this.utilisateur,
    this.pleineLargeur = false,
  });

  final PlateformeCnx plateforme;
  final StatutPlateforme statut;
  final Utilisateur utilisateur;
  final bool pleineLargeur;

  // Vrai quand un bouton s'affiche.
  static bool aUneAction(PlateformeCnx plateforme, StatutPlateforme statut) =>
      statut != StatutPlateforme.actif || plateforme.aUnAccesNatif;

  @override
  ConsumerState<ActionPlateforme> createState() => _ActionPlateformeState();
}

class _ActionPlateformeState extends ConsumerState<ActionPlateforme> {
  bool _ouverture = false;

  // Avec plusieurs entreprises, le compte choisit celle à ouvrir dans CNX ONE.
  Future<void> _ouvrirCnxOne() async {
    if (Environnement.urlRetourCnxOne.isEmpty) {
      afficherMessage(
        context,
        "L'ouverture de CNX ONE n'est pas encore configurée sur l'application.",
        erreur: true,
      );
      return;
    }
    final etat = await ref.read(etatCnxOneProvider.future);
    if (!mounted) return;
    int? idEntreprise = etat.entreprises.firstOrNull?.id;
    if (etat.entreprises.length > 1) {
      idEntreprise = await _choisirEntreprise(etat);
      if (idEntreprise == null) return;
    }
    setState(() => _ouverture = true);
    final resultat = await ref
        .read(depotMesDemandesProvider)
        .autorisationCnxOne(idEntreprise: idEntreprise);
    if (!mounted) return;
    setState(() => _ouverture = false);
    switch (resultat) {
      case Succes(:final donnee):
        await ouvrirPageWeb(donnee);
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  Future<int?> _choisirEntreprise(EtatCnxOne etat) => showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (contexte) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'Ouvrir CNX ONE pour…',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          for (final e in etat.entreprises)
            ListTile(
              leading: const Icon(Icons.business_rounded, color: CouleursCnx.primaire),
              title: Text(e.nom.isEmpty ? 'Entreprise ${e.id}' : e.nom),
              onTap: () => Navigator.of(contexte).pop(e.id),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.plateforme;
    if (!ActionPlateforme.aUneAction(p, widget.statut)) return const SizedBox.shrink();
    final ouvrir = widget.statut == StatutPlateforme.actif;
    final libelle = ouvrir ? (_ouverture ? 'Ouverture…' : 'Ouvrir') : "Demander l'accès";
    final VoidCallback? action = ouvrir
        ? (_ouverture ? null : _ouvrirCnxOne)
        : widget.utilisateur.peut('client.home.platforms.request-access')
        ? () => demander(context, ref, demandeAcces(p))
        : null;

    if (!widget.pleineLargeur) {
      return BoutonLigneDemandes(libelle: libelle, surAppui: action, plein: ouvrir);
    }
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: action,
        style: FilledButton.styleFrom(
          backgroundColor: CouleursCnx.primaire,
          disabledBackgroundColor: CouleursDemandes.gris,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Text(libelle),
      ),
    );
  }
}
