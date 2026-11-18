import 'package:flutter/material.dart';

import '../../../composants/etats_affichage.dart';
import '../../../noyau/theme/couleurs.dart';
import '../modeles_notifications.dart';
import 'aucune_notification.dart';
import 'intertitre_periode.dart';
import 'ligne_notification.dart';

// Contenu de la liste : chargement, erreur, état vide, ou les notifications
// par période, suivies de « Charger plus » tant qu'il reste des pages.
class ListeNotifications extends StatelessWidget {
  const ListeNotifications({
    super.key,
    required this.groupes,
    required this.rienCharge,
    required this.chargement,
    required this.fin,
    required this.filtreActif,
    required this.nonLuesSeulement,
    required this.surOuverture,
    required this.surLue,
    required this.surSuite,
    required this.surRecharger,
    this.erreur,
  });

  final List<(PeriodeNotification, List<NotificationRecue>)> groupes;

  // Aucune notification chargée, avant même le filtre par catégorie.
  final bool rienCharge;
  final bool chargement;
  final bool fin;
  final bool filtreActif;
  final bool nonLuesSeulement;
  final String? erreur;
  final void Function(NotificationRecue, NotificationFormatee) surOuverture;
  final ValueChanged<NotificationRecue> surLue;
  final VoidCallback surSuite;
  final Future<void> Function() surRecharger;

  bool get _resteDesNonLues => groupes.any((groupe) => groupe.$2.any((n) => !n.estLue));

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: surRecharger,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          ..._contenu(),
          if (!rienCharge && !fin) _BoutonSuite(enCours: chargement, surAppui: surSuite),
          if (!rienCharge && !chargement && erreur != null) _MessageErreur(erreur!),
        ],
      ),
    );
  }

  List<Widget> _contenu() {
    if (rienCharge && chargement) {
      return const [Padding(padding: EdgeInsets.only(top: 60), child: AffichageChargement())];
    }
    if (rienCharge && erreur != null) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 40),
          child: AffichageErreur(message: erreur!, surReessai: surRecharger),
        ),
      ];
    }
    if (groupes.isEmpty) {
      return [AucuneNotification(filtreActif: filtreActif, nonLuesSeulement: nonLuesSeulement)];
    }
    return [
      for (final (periode, liste) in groupes) ...[
        IntertitrePeriode(periode.libelle),
        for (final notification in liste)
          LigneNotification(notification: notification, surAppui: surOuverture, surLue: surLue),
      ],
      if (_resteDesNonLues) const _AideGlisser(),
    ];
  }
}

class _AideGlisser extends StatelessWidget {
  const _AideGlisser();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Text(
        'Glissez une notification vers la droite pour la marquer comme lue.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: Color(0xFF8D97A5)),
      ),
    );
  }
}

class _BoutonSuite extends StatelessWidget {
  const _BoutonSuite({required this.enCours, required this.surAppui});

  final bool enCours;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Center(
        child: enCours
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : TextButton(
                onPressed: surAppui,
                style: TextButton.styleFrom(
                  foregroundColor: CouleursCnx.primaire,
                  minimumSize: const Size(160, 44),
                ),
                child: const Text('Charger plus', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
      ),
    );
  }
}

class _MessageErreur extends StatelessWidget {
  const _MessageErreur(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12.5, color: CouleursCnx.erreur),
      ),
    );
  }
}
