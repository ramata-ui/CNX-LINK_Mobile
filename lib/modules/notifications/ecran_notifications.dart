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

// Notifications, dans le style du modèle choisi par l'utilisatrice et avec les
// fonctions de la cloche du site web : sélecteur Tout / Non lu, catégories, liste
// par pages de 12 avec « Charger plus ». Un appui ouvre l'élément concerné et
// marque la notification lue ; glisser vers la droite la marque lue sans l'ouvrir.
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
  // Vers « Non lu », les non lues déjà chargées restent affichées pendant la demande.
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

  @override
  Widget build(BuildContext context) {
    // La catégorie n'est pas encore filtrée par le serveur : on refiltre ce qui est chargé.
    final categorie = _categorie;
    final visibles = trierNotifications([
      for (final n in _notifications)
        if (categorie == null || n.categorie == categorie) n,
    ]);

    return Scaffold(
      backgroundColor: CouleursCnx.surface,
      body: Column(
        children: [
          _Entete(toutEnCours: _toutEnCours, surToutMarquerLu: _nonLues > 0 ? _toutMarquerLu : null),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: _Segments(nonLuesSeulement: _nonLuesSeulement, nonLues: _nonLues, surChoix: (v) => _changerFiltre(nonLues: v)),
          ),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _Categorie(libelle: 'Toutes', choisie: categorie == null, surAppui: () => _changerFiltre(toutesCategories: true)),
                for (final c in CategorieNotification.values)
                  _Categorie(libelle: c.libelle, choisie: categorie == c, surAppui: () => _changerFiltre(categorie: c)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEEF0F2)),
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
                  else if (visibles.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 60),
                      child: AffichageVide(
                        icone: Icons.notifications_none_rounded,
                        titre: 'Aucune notification',
                        texte: _nonLuesSeulement ? 'Vous avez tout lu.' : null,
                      ),
                    )
                  else ...[
                    for (final notification in visibles) ...[
                      _Ligne(notification: notification, surAppui: _ouvrir, surLue: _marquerLue),
                      const Divider(height: 1, thickness: 1, color: Color(0xFFF1F2F4)),
                    ],
                    if (visibles.any((n) => !n.estLue))
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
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

// En-tête du modèle : retour à gauche, titre centré, coche double « Tout marquer comme lu » à droite.
class _Entete extends StatelessWidget {
  const _Entete({required this.toutEnCours, required this.surToutMarquerLu});

  final bool toutEnCours;
  final VoidCallback? surToutMarquerLu;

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
              icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF6B7280)),
            ),
            const Expanded(
              child: Text(
                'Notifications',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            if (toutEnCours)
              const SizedBox(width: 48, child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))))
            else
              IconButton(
                tooltip: 'Tout marquer comme lu',
                onPressed: surToutMarquerLu,
                color: CouleursCnx.primaire,
                disabledColor: const Color(0xFFC4CAD3),
                icon: const Icon(Icons.done_all_rounded),
              ),
          ],
        ),
      ),
    );
  }
}

// Sélecteur segmenté « Tout / Non lu », le nombre de non lues dans le second.
class _Segments extends StatelessWidget {
  const _Segments({required this.nonLuesSeulement, required this.nonLues, required this.surChoix});

  final bool nonLuesSeulement;
  final int nonLues;
  final ValueChanged<bool> surChoix;

  @override
  Widget build(BuildContext context) {
    Widget segment(String libelle, bool valeur) {
      final choisi = nonLuesSeulement == valeur;
      return Expanded(
        child: GestureDetector(
          onTap: choisi ? null : () => surChoix(valeur),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: choisi ? CouleursCnx.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              boxShadow: choisi ? const [BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 1))] : null,
            ),
            child: Text(
              libelle,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: choisi ? FontWeight.w700 : FontWeight.w500,
                color: choisi ? CouleursCnx.texte : const Color(0xFF6B7280),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0xFFF1F3F5), borderRadius: BorderRadius.circular(11)),
      child: Row(children: [segment('Tout', false), segment(nonLues > 0 ? 'Non lu · $nonLues' : 'Non lu', true)]),
    );
  }
}

// Catégories du site web, en petites pastilles sous le sélecteur.
class _Categorie extends StatelessWidget {
  const _Categorie({required this.libelle, required this.choisie, required this.surAppui});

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
          onTap: choisie
              ? null
              : () {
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

// Une notification : petite icône du type, type en gris, texte, heure à droite.
// Non lue : fond teinté ; glisser vers la droite la marque comme lue.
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

    final ligne = Material(
      color: lue ? CouleursCnx.surface : const Color(0xFFEAF6F0),
      child: InkWell(
        onTap: () => surAppui(notification, formatee),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: lue ? const Color(0xFFF1F3F5) : CouleursCnx.surface,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: photo != null
                    ? Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, _, _) => Icon(type.icone, size: 18, color: const Color(0xFF6B7280)))
                    : Icon(type.icone, size: 18, color: lue ? const Color(0xFF6B7280) : CouleursCnx.primaire),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(type.libelle, style: const TextStyle(fontSize: 12.5, color: Color(0xFF8D97A5))),
                        ),
                        if (notification.creeLe != null)
                          Text(FormatCnx.depuis(notification.creeLe!), style: const TextStyle(fontSize: 12, color: Color(0xFF8D97A5))),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatee.titre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, height: 1.35, fontWeight: lue ? FontWeight.w500 : FontWeight.w700),
                    ),
                    if (formatee.message.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        formatee.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF4B5563)),
                      ),
                    ],
                  ],
                ),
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
