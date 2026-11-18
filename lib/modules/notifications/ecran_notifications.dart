import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../composants/defilement.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_notifications.dart';
import 'modeles_notifications.dart';
import 'type_notification.dart';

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
    final resultat = await ref.read(depotNotificationsProvider).page(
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

  void _changerFiltre({bool? nonLues, CategorieNotification? categorie, bool toutesCategories = false}) {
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
    if (resultat case Echec(:final erreur) when mounted) afficherMessage(context, erreur.message, erreur: true);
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
    const onglets = {Routes.pipeline, Routes.documents, Routes.rendezVous, Routes.profil, Routes.tableauDeBord};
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
    final choix = await showModalBottomSheet<_ChoixMenu>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _FeuilleMenu(nonLuesSeulement: _nonLuesSeulement, nonLues: _nonLues),
    );
    if (!mounted) return;
    switch (choix) {
      case _ChoixMenu.toutMarquerLu:
        await _toutMarquerLu();
      case _ChoixMenu.basculerNonLues:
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
    final filtreActif = _nonLuesSeulement || categorie != null;

    return Scaffold(
      backgroundColor: CouleursCnx.surface,
      body: Column(
        children: [
          _Entete(toutEnCours: _toutEnCours, surMenu: _ouvrirMenu),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _Pastille(
                  libelle: _nonLues > 0 ? 'Non lues · $_nonLues' : 'Non lues',
                  choisie: _nonLuesSeulement,
                  surAppui: () => _changerFiltre(nonLues: !_nonLuesSeulement),
                ),
                Container(width: 1, margin: const EdgeInsets.fromLTRB(4, 8, 10, 8), color: const Color(0xFFE2E5E9)),
                _Pastille(libelle: 'Toutes', choisie: categorie == null, surAppui: () => _changerFiltre(toutesCategories: true)),
                for (final c in CategorieNotification.values)
                  _Pastille(libelle: c.libelle, choisie: categorie == c, surAppui: () => _changerFiltre(categorie: c)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: RefreshIndicator(
              color: CouleursCnx.primaire,
              onRefresh: _recharger,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  if (_notifications.isEmpty && _chargement)
                    const Padding(padding: EdgeInsets.only(top: 60), child: AffichageChargement())
                  else if (_notifications.isEmpty && _erreur != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: AffichageErreur(message: _erreur!, surReessai: _recharger),
                    )
                  else if (groupes.isEmpty)
                    _AucuneNotification(filtreActif: filtreActif, nonLuesSeulement: _nonLuesSeulement)
                  else ...[
                    for (final (periode, liste) in groupes) ...[
                      _Intertitre(periode.libelle),
                      for (final notification in liste) _Ligne(notification: notification, surAppui: _ouvrir, surLue: _marquerLue),
                    ],
                    if (groupes.any((g) => g.$2.any((n) => !n.estLue)))
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Text(
                          'Glissez une notification vers la droite pour la marquer comme lue.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Color(0xFF8D97A5)),
                        ),
                      ),
                  ],
                  if (_notifications.isNotEmpty && !_fin) ...[
                    const SizedBox(height: 14),
                    Center(
                      child: _chargement
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                          : TextButton(
                              onPressed: _chargerSuite,
                              style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire, minimumSize: const Size(160, 44)),
                              child: const Text('Charger plus', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                    ),
                  ],
                  if (_notifications.isNotEmpty && _erreur != null && !_chargement)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(_erreur!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: CouleursCnx.erreur)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// En-tête du modèle : chevron retour, titre à gauche, menu ⋮ à droite.
class _Entete extends StatelessWidget {
  const _Entete({required this.toutEnCours, required this.surMenu});

  final bool toutEnCours;
  final VoidCallback surMenu;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Retour',
              onPressed: () => context.canPop() ? context.pop() : context.go(Routes.tableauDeBord),
              icon: const Icon(Icons.chevron_left_rounded, size: 28, color: CouleursCnx.texte),
            ),
            const Expanded(
              child: Text('Notifications', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: CouleursCnx.texte)),
            ),
            if (toutEnCours)
              const SizedBox(width: 48, child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))))
            else
              IconButton(
                tooltip: 'Options',
                onPressed: surMenu,
                icon: const Icon(Icons.more_vert_rounded, color: CouleursCnx.texte),
              ),
          ],
        ),
      ),
    );
  }
}

enum _ChoixMenu { toutMarquerLu, basculerNonLues }

// Feuille du bas du modèle : un bloc d'actions, puis « Annuler » séparé.
class _FeuilleMenu extends StatelessWidget {
  const _FeuilleMenu({required this.nonLuesSeulement, required this.nonLues});

  final bool nonLuesSeulement;
  final int nonLues;

  @override
  Widget build(BuildContext context) {
    Widget action(String libelle, {_ChoixMenu? choix, Color couleur = CouleursCnx.texte, bool gras = false}) => InkWell(
          onTap: () => Navigator.of(context).pop(choix),
          child: SizedBox(
            height: 54,
            child: Center(
              child: Text(libelle, style: TextStyle(fontSize: gras ? 16 : 15, fontWeight: gras ? FontWeight.w600 : FontWeight.w500, color: couleur)),
            ),
          ),
        );

    final bloc = BoxDecoration(color: CouleursCnx.surface, borderRadius: BorderRadius.circular(16));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: bloc,
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    if (nonLues > 0) ...[
                      action('Tout marquer comme lu', choix: _ChoixMenu.toutMarquerLu, couleur: CouleursCnx.primaire),
                      const Divider(height: 1, thickness: 1, color: Color(0xFFEEF0F2)),
                    ],
                    action(
                      nonLuesSeulement ? 'Afficher toutes les notifications' : 'Afficher les non lues seulement',
                      choix: _ChoixMenu.basculerNonLues,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: bloc,
              child: Material(color: Colors.transparent, child: action('Annuler', gras: true)),
            ),
          ],
        ),
      ),
    );
  }
}

// Filtre en petite pastille sous l'en-tête.
class _Pastille extends StatelessWidget {
  const _Pastille({required this.libelle, required this.choisie, required this.surAppui});

  final String libelle;
  final bool choisie;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: choisie ? CouleursCnx.primaireClair : CouleursCnx.surface,
        shape: StadiumBorder(side: BorderSide(color: choisie ? CouleursCnx.primaireVif : const Color(0xFFE2E5E9))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            revelerElement(context);
            surAppui();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: Text(
              libelle,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: choisie ? CouleursCnx.primaire : const Color(0xFF6B7280)),
            ),
          ),
        ),
      ),
    );
  }
}

// Intertitre de période (« Aujourd'hui », « Hier »…) sur une bande gris clair.
class _Intertitre extends StatelessWidget {
  const _Intertitre(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFF6F7F9),
      padding: const EdgeInsets.fromLTRB(16, 7, 16, 7),
      child: Text(texte, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF8D97A5))),
    );
  }
}

// Heure sous le texte : relative aujourd'hui, l'heure hier, le jour cette
// semaine, la date complète au-delà.
String _moment(DateTime? creeLe) {
  if (creeLe == null) return '';
  return switch (periodeNotification(creeLe)) {
    PeriodeNotification.aujourdhui => FormatCnx.depuis(creeLe),
    PeriodeNotification.hier => FormatCnx.heure(creeLe),
    PeriodeNotification.semaine => '${FormatCnx.jourSansAnnee(creeLe).split(' ').first} à ${FormatCnx.heure(creeLe)}',
    PeriodeNotification.plusAncien => '${FormatCnx.dateLongue(creeLe)} à ${FormatCnx.heure(creeLe)}',
  };
}

// Une notification : avatar rond (photo de l'expéditeur, sinon icône du type),
// titre en gras puis message, heure dessous. Non lue : fond vert pâle et point vert.
class _Ligne extends StatelessWidget {
  const _Ligne({required this.notification, required this.surAppui, required this.surLue});

  final NotificationRecue notification;
  final void Function(NotificationRecue, NotificationFormatee) surAppui;
  final ValueChanged<NotificationRecue> surLue;

  @override
  Widget build(BuildContext context) {
    final formatee = formaterNotification(notification);
    final type = typeNotification(notification);
    final lue = notification.estLue;
    final photo = formatee.photo;
    final icone = Icon(type.icone, size: 20, color: CouleursCnx.primaire);

    final ligne = Material(
      color: lue ? CouleursCnx.surface : const Color(0xFFF1F6F3),
      child: InkWell(
        onTap: () => surAppui(notification, formatee),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1F2F4)))),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: lue ? const Color(0xFFF1F3F5) : CouleursCnx.surface,
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: photo != null ? Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, _, _) => icone) : icone,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: formatee.titre, style: const TextStyle(fontWeight: FontWeight.w700, color: CouleursCnx.texte)),
                          if (formatee.message.isNotEmpty) TextSpan(text: '  ${formatee.message}'),
                        ],
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, height: 1.45, color: Color(0xFF4B5563)),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      [type.libelle, _moment(notification.creeLe)].where((t) => t.isNotEmpty).join(' · '),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8D97A5)),
                    ),
                  ],
                ),
              ),
              if (!lue)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(left: 10, top: 6),
                  decoration: const BoxDecoration(color: CouleursCnx.primaireVif, shape: BoxShape.circle),
                ),
            ],
          ),
        ),
      ),
    );

    if (lue) return ligne;
    return Dismissible(
      key: ValueKey('notification-${notification.id}'),
      direction: DismissDirection.startToEnd,
      dismissThresholds: const {DismissDirection.startToEnd: 0.25},
      // La ligne reste à sa place : elle passe seulement en « lue ».
      confirmDismiss: (_) async {
        surLue(notification);
        return false;
      },
      background: Container(
        color: CouleursCnx.primaireVif,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.done_all_rounded, color: Colors.white),
            SizedBox(height: 2),
            Text('Lue', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
      child: ligne,
    );
  }
}

// État vide du modèle : cloche dans un halo, pastille « 0 », texte et bouton.
class _AucuneNotification extends StatelessWidget {
  const _AucuneNotification({required this.filtreActif, required this.nonLuesSeulement});

  final bool filtreActif;
  final bool nonLuesSeulement;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 70, 32, 20),
      child: Column(
        children: [
          SizedBox(
            width: 130,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: const BoxDecoration(color: Color(0xFFF1F6F3), shape: BoxShape.circle),
                ),
                const Icon(Icons.notifications_rounded, size: 62, color: Color(0xFFA9D8C1)),
                Positioned(
                  top: 14,
                  right: 18,
                  child: Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: CouleursCnx.pastille,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Text('0', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            nonLuesSeulement ? 'Vous avez tout lu' : 'Aucune notification à afficher',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: CouleursCnx.primaire),
          ),
          const SizedBox(height: 8),
          Text(
            filtreActif
                ? 'Aucune notification ne correspond à ce filtre.'
                : "Vous n'avez aucune notification pour le moment. Nous vous préviendrons dès qu'il se passe quelque chose !",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, height: 1.5, color: CouleursCnx.texteSecondaire),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => context.go(Routes.tableauDeBord),
            style: FilledButton.styleFrom(
              backgroundColor: CouleursCnx.primaire,
              minimumSize: const Size(150, 44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Explorer', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
