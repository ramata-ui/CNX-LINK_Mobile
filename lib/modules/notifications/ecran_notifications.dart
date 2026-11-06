import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_notifications.dart';
import 'modeles_notifications.dart';

// Notifications, comme la maquette et la cloche du site web : nombre de non lues,
// « Tout marquer comme lu », onglets Tout / Non lu, catégories, puis la liste
// par pages de 12 avec « Charger plus ». Un appui ouvre l'élément concerné et
// marque la notification comme lue.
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

  Future<void> _recharger() async {
    _serie++;
    setState(() {
      _notifications.clear();
      _page = 0;
      _fin = false;
      _erreur = null;
    });
    await _chargerSuite();
  }

  Future<void> _chargerSuite() async {
    if (_chargement || _fin) return;
    final utilisateur = await ref.read(utilisateurConnecteProvider.future);
    if (utilisateur == null || !mounted) return;
    final serie = _serie;
    setState(() => _chargement = true);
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

  Future<void> _ouvrir(NotificationRecue notification, NotificationFormatee formatee) async {
    final lien = formatee.lien;
    if (!notification.estLue) {
      final index = _notifications.indexWhere((n) => n.id == notification.id);
      setState(() {
        if (index >= 0) _notifications[index] = notification.marqueeLue(DateTime.now());
        _nonLues = _nonLues > 0 ? _nonLues - 1 : 0;
      });
      final resultat = await ref.read(depotNotificationsProvider).marquerLue(notification.id);
      ref.invalidate(nombreNotificationsNonLuesProvider);
      if (resultat case Echec(:final erreur) when mounted) afficherMessage(context, erreur.message, erreur: true);
    }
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
      backgroundColor: CouleursCnx.fondEcran,
      body: Column(
        children: [
          _Entete(nonLues: _nonLues, toutEnCours: _toutEnCours, surToutMarquerLu: _nonLues > 0 ? _toutMarquerLu : null),
          Expanded(
            child: RefreshIndicator(
              color: CouleursCnx.primaire,
              onRefresh: _recharger,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _Onglets(nonLuesSeulement: _nonLuesSeulement, surChoix: (v) => _changerFiltre(nonLues: v)),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _Pastille(libelle: 'Toutes', choisie: categorie == null, surAppui: () => _changerFiltre(toutesCategories: true)),
                        for (final c in CategorieNotification.values)
                          _Pastille(libelle: c.libelle, choisie: categorie == c, surAppui: () => _changerFiltre(categorie: c)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_notifications.isEmpty && _chargement)
                    const Padding(padding: EdgeInsets.only(top: 40), child: AffichageChargement())
                  else if (_notifications.isEmpty && _erreur != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: AffichageErreur(message: _erreur!, surReessai: _recharger),
                    )
                  else if (visibles.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: AffichageVide(
                        icone: Icons.notifications_none_rounded,
                        titre: 'Aucune notification',
                        texte: _nonLuesSeulement ? 'Vous avez tout lu.' : null,
                      ),
                    )
                  else
                    _Liste(notifications: visibles, surAppui: _ouvrir),
                  if (_notifications.isNotEmpty && !_fin) ...[
                    const SizedBox(height: 14),
                    Center(
                      child: _chargement
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                          : OutlinedButton(
                              onPressed: _chargerSuite,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: CouleursCnx.texte,
                                backgroundColor: CouleursCnx.surface,
                                side: const BorderSide(color: Color(0xFFE5E7EB)),
                                minimumSize: const Size(160, 44),
                                shape: const StadiumBorder(),
                              ),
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

// En-tête de la maquette : titre, « N non lues », « Tout marquer comme lu » et fermeture.
class _Entete extends StatelessWidget {
  const _Entete({required this.nonLues, required this.toutEnCours, required this.surToutMarquerLu});

  final int nonLues;
  final bool toutEnCours;
  final VoidCallback? surToutMarquerLu;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Notifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text(
                      nonLues == 0 ? 'Tout est lu' : '$nonLues non lue${nonLues > 1 ? 's' : ''}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: nonLues == 0 ? CouleursCnx.texteSecondaire : CouleursCnx.primaire,
                      ),
                    ),
                  ],
                ),
              ),
              if (surToutMarquerLu != null || toutEnCours)
                TextButton(
                  onPressed: toutEnCours ? null : surToutMarquerLu,
                  style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire, minimumSize: const Size(0, 44)),
                  child: toutEnCours
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Tout marquer comme lu', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              const SizedBox(width: 4),
              Tooltip(
                message: 'Fermer',
                child: Material(
                  color: CouleursCnx.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => context.canPop() ? context.pop() : context.go(Routes.tableauDeBord),
                    child: const SizedBox(width: 44, height: 44, child: Icon(Icons.close_rounded, size: 22)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Onglets « Tout » et « Non lu », soulignés en vert comme la cloche du site web.
class _Onglets extends StatelessWidget {
  const _Onglets({required this.nonLuesSeulement, required this.surChoix});

  final bool nonLuesSeulement;
  final ValueChanged<bool> surChoix;

  @override
  Widget build(BuildContext context) {
    Widget onglet(String libelle, bool valeur) {
      final choisi = nonLuesSeulement == valeur;
      return InkWell(
        onTap: choisi ? null : () => surChoix(valeur),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: choisi ? CouleursCnx.primaireVif : Colors.transparent, width: 2.5)),
          ),
          child: Text(
            libelle,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: choisi ? CouleursCnx.texte : const Color(0xFF8D97A5)),
          ),
        ),
      );
    }

    return Row(children: [onglet('Tout', false), const SizedBox(width: 20), onglet('Non lu', true)]);
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille({required this.libelle, required this.choisie, required this.surAppui});

  final String libelle;
  final bool choisie;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: choisie ? const Color(0xFF4B5563) : const Color(0xFFE7EAEE),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: choisie ? null : surAppui,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Text(
              libelle,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: choisie ? Colors.white : CouleursCnx.texte),
            ),
          ),
        ),
      ),
    );
  }
}

// Un seul bloc blanc arrondi, une ligne par notification, comme la maquette.
class _Liste extends StatelessWidget {
  const _Liste({required this.notifications, required this.surAppui});

  final List<NotificationRecue> notifications;
  final void Function(NotificationRecue, NotificationFormatee) surAppui;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDEFF2)),
      ),
      child: Column(
        children: [
          for (final (index, notification) in notifications.indexed) ...[
            if (index > 0) const Divider(height: 1, thickness: 1, color: Color(0xFFF1F2F4)),
            _Ligne(notification: notification, surAppui: surAppui),
          ],
        ],
      ),
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.notification, required this.surAppui});

  final NotificationRecue notification;
  final void Function(NotificationRecue, NotificationFormatee) surAppui;

  @override
  Widget build(BuildContext context) {
    final formatee = formaterNotification(notification);
    final lue = notification.estLue;
    final photo = formatee.photo;
    return Material(
      color: lue ? CouleursCnx.surface : const Color(0xFFF6FBF8),
      child: InkWell(
        onTap: () => surAppui(notification, formatee),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: CouleursCnx.primaireClair,
                foregroundImage: photo == null ? null : NetworkImage(photo),
                onForegroundImageError: photo == null ? null : (_, _) {},
                child: const Icon(Icons.notifications_rounded, size: 18, color: CouleursCnx.primaire),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            formatee.titre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 14, fontWeight: lue ? FontWeight.w600 : FontWeight.w800),
                          ),
                        ),
                        if (notification.creeLe != null) ...[
                          const SizedBox(width: 8),
                          Text(FormatCnx.depuis(notification.creeLe!), style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire)),
                        ],
                      ],
                    ),
                    if (formatee.message.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        formatee.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, height: 1.4, color: CouleursCnx.texteSecondaire),
                      ),
                    ],
                  ],
                ),
              ),
              if (!lue) ...[
                const SizedBox(width: 8),
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: CouleursCnx.primaireVif, shape: BoxShape.circle),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
