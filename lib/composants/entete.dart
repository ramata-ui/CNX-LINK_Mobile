import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../modules/notifications/depot_notifications.dart';
import '../modules/visite_guidee/cible_visite.dart';
import '../noyau/navigation/routes.dart';
import '../noyau/theme/couleurs.dart';

// En-tête des pages (maquette « Composant · En-tête ») :
// retour éventuel, titre, recherche facultative, cloche des notifications et,
// sur les onglets, le menu ☰ à droite.
class Entete extends StatelessWidget {
  const Entete({
    super.key,
    required this.titre,
    this.avecRetour = false,
    this.notificationsNonLues = 0,
    this.surRecherche,
    this.action,
    this.afficherNotifications = true,
    this.avecMarque = false,
    this.surRetour,
  });

  // Retour interne à l'onglet (remonter d'un dossier) : flèche à gauche, le menu ☰ reste.
  final VoidCallback? surRetour;

  final String titre;

  // Accueil, comme Facebook : le logo et le nom « CNX Link » à gauche à la place
  // du titre, la cloche puis le menu ☰ à droite.
  final bool avecMarque;

  // Vrai pour une page ouverte par-dessus un onglet : flèche retour au lieu du menu.
  final bool avecRetour;
  final int notificationsNonLues;
  final VoidCallback? surRecherche;

  // Bouton propre à la page, placé avant la cloche (ex. « Nouvelle requête » d'une fiche projet).
  final Widget? action;
  final bool afficherNotifications;

  @override
  Widget build(BuildContext context) {
    if (avecMarque) return _enTeteMarque(context);
    return Material(
      color: CouleursCnx.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(
            children: [
              // Page ouverte par-dessus un onglet : retour à gauche. Un onglet n'a
              // que son titre à gauche ; le menu ☰ est à droite, comme sur l'Accueil.
              if (avecRetour || surRetour != null) ...[
                BoutonRond(
                  icone: Icons.chevron_left_rounded,
                  libelle: 'Retour',
                  surAppui:
                      surRetour ??
                      () => context.canPop() ? context.pop() : context.go(Routes.tableauDeBord),
                ),
                const SizedBox(width: 8),
              ] else
                const SizedBox(width: 4),
              Expanded(
                child: Text(
                  titre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              if (surRecherche != null) ...[
                const SizedBox(width: 8),
                BoutonRond(
                  icone: Icons.search_rounded,
                  libelle: 'Rechercher',
                  surAppui: surRecherche!,
                ),
              ],
              if (action != null) ...[const SizedBox(width: 8), action!],
              if (afficherNotifications) ...[
                const SizedBox(width: 8),
                _BoutonNotifications(nonLuesForcees: notificationsNonLues),
              ],
              if (!avecRetour) ...[
                const SizedBox(width: 8),
                BoutonRond(
                  icone: Icons.menu_rounded,
                  libelle: 'Ouvrir le menu',
                  surAppui: () => Scaffold.of(context).openDrawer(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

extension on Entete {
  Widget _enTeteMarque(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    label: 'CNX Link',
                    image: true,
                    // Logo officiel du site (v3) : « CNX » vert, « Link » argent.
                    child: Image.asset(
                      'assets/images/logo_cnx_link_v3.png',
                      height: 30,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              if (surRecherche != null) ...[
                BoutonRond(
                  icone: Icons.search_rounded,
                  libelle: 'Rechercher',
                  surAppui: surRecherche!,
                ),
                const SizedBox(width: 8),
              ],
              if (action != null) ...[action!, const SizedBox(width: 8)],
              if (afficherNotifications) ...[
                _BoutonNotifications(nonLuesForcees: notificationsNonLues),
                const SizedBox(width: 8),
              ],
              CibleVisite(
                nom: 'bouton-menu',
                child: BoutonRond(
                  icone: Icons.menu_rounded,
                  libelle: 'Ouvrir le menu',
                  surAppui: () => Scaffold.of(context).openDrawer(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Bouton rond gris de 44 px, utilisé dans l'en-tête.
class BoutonRond extends StatelessWidget {
  const BoutonRond({super.key, required this.icone, required this.libelle, required this.surAppui});

  final IconData icone;
  final String libelle;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: libelle,
      child: Material(
        color: CouleursCnx.fondBoutonRond,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: surAppui,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icone, size: 22, color: CouleursCnx.texte),
          ),
        ),
      ),
    );
  }
}

// Cloche avec le nombre de non lues du compte (relu chaque minute) ; un nombre
// passé à l'en-tête reste prioritaire.
class _BoutonNotifications extends ConsumerWidget {
  const _BoutonNotifications({required this.nonLuesForcees});

  final int nonLuesForcees;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nonLues = nonLuesForcees > 0
        ? nonLuesForcees
        : ref.watch(nombreNotificationsNonLuesProvider).value ?? 0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        BoutonRond(
          icone: Icons.notifications_none_rounded,
          libelle: 'Notifications',
          surAppui: () => context.push(Routes.notifications),
        ),
        if (nonLues > 0)
          Positioned(
            top: -6,
            right: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18),
              height: 18,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: CouleursCnx.pastille,
                borderRadius: BorderRadius.circular(9),
              ),
              alignment: Alignment.center,
              child: Text(
                nonLues > 99 ? '99+' : '$nonLues',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
