import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../modules/linky/fenetre_linky.dart';
import '../modules/notifications/depot_notifications.dart';
import 'linky.dart';
import '../noyau/navigation/routes.dart';
import '../noyau/theme/couleurs.dart';

// En-tête des pages (maquette « Composant · En-tête ») :
// bouton menu ou retour, titre, recherche facultative et cloche des notifications.
class Entete extends StatelessWidget {
  const Entete({
    super.key,
    required this.titre,
    this.avecRetour = false,
    this.notificationsNonLues = 0,
    this.surRecherche,
    this.action,
    this.afficherNotifications = true,
  });

  final String titre;

  // Vrai pour une page ouverte par-dessus un onglet : flèche retour au lieu du menu.
  final bool avecRetour;
  final int notificationsNonLues;
  final VoidCallback? surRecherche;

  // Bouton propre à la page, placé avant la cloche (ex. « Nouvelle requête » d'une fiche projet).
  final Widget? action;
  final bool afficherNotifications;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(
            children: [
              if (avecRetour)
                BoutonRond(
                  icone: Icons.chevron_left_rounded,
                  libelle: 'Retour',
                  surAppui: () => context.canPop() ? context.pop() : context.go(Routes.tableauDeBord),
                )
              else
                BoutonRond(
                  icone: Icons.menu_rounded,
                  libelle: 'Ouvrir le menu',
                  surAppui: () => Scaffold.of(context).openDrawer(),
                ),
              const SizedBox(width: 8),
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
                BoutonRond(icone: Icons.search_rounded, libelle: 'Rechercher', surAppui: surRecherche!),
              ],
              if (action != null) ...[const SizedBox(width: 8), action!],
              if (afficherNotifications) ...[
                const SizedBox(width: 8),
                const _BoutonLinky(),
                const SizedBox(width: 8),
                _BoutonNotifications(nonLuesForcees: notificationsNonLues),
              ],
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

// Linky qui cligne des yeux, comme la bulle du site web : ouvre le chat.
class _BoutonLinky extends StatelessWidget {
  const _BoutonLinky();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Demander à Linky',
      child: Material(
        color: CouleursCnx.fondBoutonRond,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => ouvrirLinky(context),
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Center(child: ImageLinky(ExpressionLinky.clignement, taille: 34)),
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
    final nonLues = nonLuesForcees > 0 ? nonLuesForcees : ref.watch(nombreNotificationsNonLuesProvider).value ?? 0;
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
              decoration: BoxDecoration(color: CouleursCnx.pastille, borderRadius: BorderRadius.circular(9)),
              alignment: Alignment.center,
              child: Text(
                nonLues > 99 ? '99+' : '$nonLues',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }
}
