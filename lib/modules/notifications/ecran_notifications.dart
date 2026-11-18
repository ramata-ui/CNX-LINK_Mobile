import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_notifications.dart';
import 'modeles_notifications.dart';
import 'widgets/barre_filtres_notifications.dart';
import 'widgets/entete_notifications.dart';
import 'widgets/feuille_menu_notifications.dart';
import 'widgets/liste_notifications.dart';

// Notifications, dans le style du modèle choisi par l'utilisatrice (liste par
// jour, avatar rond, heure sous le texte, menu ⋮ en feuille du bas) et avec les
// fonctions de la cloche du site web : Tout / Non lues, catégories, pages de 12
// avec « Charger plus », tout marquer comme lu. Un appui ouvre l'élément
// concerné et marque la notification lue ; glisser vers la droite la marque
// lue sans l'ouvrir. Le site ne permet pas de supprimer une notification :
// l'application non plus.
class EcranNotifications extends ConsumerStatefulWidget {
  const EcranNotifications({super.key});

  @override
  ConsumerState<EcranNotifications> createState() => _EcranNotificationsState();
}

class _EcranNotificationsState extends ConsumerState<EcranNotifications> {
  final List<NotificationRecue> _notifications = [];
  bool _nonLuesSeulement = false;
  CategorieNotification? _categorie;
  int _page = 0;
  int _nonLues = 0;
  bool _chargement = false;
  bool _fin = false;
  bool _toutEnCours = false;
  String? _erreur;

  // Numéro de la série de chargement : un changement de filtre ignore les réponses en retard.
  int _serie = 0;

  @override
  void initState() {
    super.initState();
    _recharger();
  }

  // Repart de la page 1. Un chargement encore en cours est abandonné : sa réponse
  // sera ignorée (numéro de série) et ne bloque plus le nouveau.
  // Vers « Non lues », les non lues déjà chargées restent affichées pendant la demande.
  Future<void> _recharger() async {
    _serie++;
    setState(() {
      if (_nonLuesSeulement) {
        _notifications.removeWhere((n) => n.estLue);
      } else {
        _notifications.clear();
      }
      _page = 0;
      _fin = false;
      _erreur = null;
      _chargement = false;
    });
    await _chargerSuite();
  }

  Future<void> _chargerSuite() async {
    if (_chargement || _fin) return;
    final serie = _serie;
    setState(() => _chargement = true);
    final utilisateur = await ref.read(utilisateurConnecteProvider.future);
    if (!mounted || serie != _serie) return;
    if (utilisateur == null) {
      setState(() => _chargement = false);
      return;
    }
    final resultat = await ref
        .read(depotNotificationsProvider)
        .page(
          utilisateur.id,
          numero: _page + 1,
          nonLuesSeulement: _nonLuesSeulement,
          categorie: _categorie,
        );
    if (!mounted || serie != _serie) return;
    setState(() {
      _chargement = false;
      switch (resultat) {
        case Succes(:final donnee):
          _page++;
          _nonLues = donnee.nonLues;
          // Une page vide marque la fin, comme sur le site web.
          _fin = donnee.notifications.isEmpty;
          final connus = {for (final n in _notifications) n.id};
          _notifications.addAll(donnee.notifications.where((n) => !connus.contains(n.id)));
        case Echec(:final erreur):
          _erreur = erreur.message;
      }
    });
  }

  void _changerFiltre({
    bool? nonLues,
    CategorieNotification? categorie,
    bool toutesCategories = false,
  }) {
    if (nonLues != null) _nonLuesSeulement = nonLues;
    if (categorie != null || toutesCategories) _categorie = categorie;
    _recharger();
  }

  // Marque lue sur place, puis prévient le serveur.
  Future<void> _marquerLue(NotificationRecue notification) async {
    if (notification.estLue) return;
    final index = _notifications.indexWhere((n) => n.id == notification.id);
    setState(() {
      if (index >= 0) _notifications[index] = notification.marqueeLue(DateTime.now());
      _nonLues = _nonLues > 0 ? _nonLues - 1 : 0;
    });
    final resultat = await ref.read(depotNotificationsProvider).marquerLue(notification.id);
    ref.invalidate(nombreNotificationsNonLuesProvider);
    if (resultat case Echec(:final erreur) when mounted) {
      afficherMessage(context, erreur.message, erreur: true);
    }
  }

  Future<void> _ouvrir(NotificationRecue notification, NotificationFormatee formatee) async {
    final lien = formatee.lien;
    await _marquerLue(notification);
    if (!mounted || lien == null) return;
    if (lien.startsWith('http')) {
      await launchUrl(Uri.parse(lien), mode: LaunchMode.externalApplication);
      return;
    }
    // Les onglets de la barre du bas s'ouvrent avec go, les autres pages par-dessus.
    const onglets = {
      Routes.pipeline,
      Routes.documents,
      Routes.rendezVous,
      Routes.profil,
      Routes.tableauDeBord,
    };
    onglets.contains(Uri.parse(lien).path) ? context.go(lien) : context.push(lien);
  }

  Future<void> _toutMarquerLu() async {
    setState(() => _toutEnCours = true);
    final resultat = await ref.read(depotNotificationsProvider).toutMarquerLu();
    if (!mounted) return;
    setState(() => _toutEnCours = false);
    switch (resultat) {
      case Succes():
        final maintenant = DateTime.now();
        setState(() {
          for (var i = 0; i < _notifications.length; i++) {
            _notifications[i] = _notifications[i].marqueeLue(maintenant);
          }
          _nonLues = 0;
          if (_nonLuesSeulement) _notifications.clear();
        });
        ref.invalidate(nombreNotificationsNonLuesProvider);
        afficherMessage(context, 'Toutes les notifications ont été marquées comme lues.');
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  // Menu ⋮ du modèle : feuille du bas avec les actions, puis « Annuler » à part.
  Future<void> _ouvrirMenu() async {
    final choix = await showModalBottomSheet<ChoixMenuNotifications>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          FeuilleMenuNotifications(nonLuesSeulement: _nonLuesSeulement, nonLues: _nonLues),
    );
    if (!mounted) return;
    switch (choix) {
      case ChoixMenuNotifications.toutMarquerLu:
        await _toutMarquerLu();
      case ChoixMenuNotifications.basculerNonLues:
        _changerFiltre(nonLues: !_nonLuesSeulement);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // La catégorie n'est pas encore filtrée par le serveur : on refiltre ce qui est chargé.
    final categorie = _categorie;
    final groupes = grouperParPeriode([
      for (final n in _notifications)
        if (categorie == null || n.categorie == categorie) n,
    ]);

    return Scaffold(
      backgroundColor: CouleursCnx.surface,
      body: Column(
        children: [
          EnteteNotifications(toutEnCours: _toutEnCours, surMenu: _ouvrirMenu),
          BarreFiltresNotifications(
            nonLuesSeulement: _nonLuesSeulement,
            nonLues: _nonLues,
            categorie: categorie,
            surNonLues: () => _changerFiltre(nonLues: !_nonLuesSeulement),
            surCategorie: (valeur) => valeur == null
                ? _changerFiltre(toutesCategories: true)
                : _changerFiltre(categorie: valeur),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListeNotifications(
              groupes: groupes,
              rienCharge: _notifications.isEmpty,
              chargement: _chargement,
              fin: _fin,
              filtreActif: _nonLuesSeulement || categorie != null,
              nonLuesSeulement: _nonLuesSeulement,
              erreur: _erreur,
              surOuverture: _ouvrir,
              surLue: _marquerLue,
              surSuite: _chargerSuite,
              surRecharger: _recharger,
            ),
          ),
        ],
      ),
    );
  }
}
