import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../modules/cnx_brand/depot_cnx_brand.dart';
import '../modules/support/depot_support.dart';
import '../modules/visite_guidee/cible_visite.dart';
import '../modules/visite_guidee/controleur_visites.dart';
import '../noyau/format/format_cnx.dart';
import '../noyau/navigation/routes.dart';
import '../noyau/session/privileges.dart';
import '../noyau/session/session.dart';
import '../noyau/session/utilisateur.dart';
import '../noyau/session/utilisateur_connecte.dart';
import '../noyau/theme/couleurs.dart';

// Menu ☰ : en tête, la photo (ou les initiales), le nom et l'e-mail de
// l'utilisateur ; puis les modules secondaires, une pastille sur « Requêtes »
// pour les messages non lus ; en bas, le bouton de déconnexion.
class MenuLateral extends ConsumerWidget {
  const MenuLateral({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final voitSupport = utilisateur?.peut('client.support') ?? false;
    final nonLus = voitSupport
        ? (ref.watch(requetesProvider).value ?? const []).fold<int>(
            0,
            (total, requete) => total + requete.nonLus,
          )
        : 0;
    // Point vert tant qu'un document mis en avant n'a pas été ouvert, comme sur le site.
    final voitBrand = utilisateur?.peut('client.brand') ?? false;

    return Drawer(
      width: 280,
      backgroundColor: CouleursCnx.menu,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (utilisateur != null) _EnteteUtilisateur(utilisateur),
              const SizedBox(height: 18),
              const Divider(height: 1, color: _CouleursMenu.trait),
              const SizedBox(height: 12),
              if (utilisateur?.peut('client.home') ?? false)
                const CibleVisite(
                  nom: 'menu-mes-demandes',
                  child: _EntreeMenu(
                    icone: Icons.assignment_outlined,
                    libelle: 'Mes demandes',
                    chemin: Routes.mesDemandes,
                  ),
                ),
              if (voitSupport)
                CibleVisite(
                  nom: 'menu-requetes',
                  child: _EntreeMenu(
                    icone: Icons.support_agent_rounded,
                    libelle: 'Requêtes',
                    chemin: Routes.requetes,
                    pastille: nonLus > 0 ? (nonLus > 99 ? '99+' : '$nonLus') : null,
                  ),
                ),
              const CibleVisite(
                nom: 'menu-annonces',
                child: _EntreeMenu(
                  icone: Icons.campaign_outlined,
                  libelle: 'Annonces',
                  chemin: Routes.annonces,
                ),
              ),
              if (voitBrand)
                CibleVisite(
                  nom: 'menu-cnx-brand',
                  child: _EntreeMenu(
                    icone: Icons.palette_outlined,
                    libelle: 'CNX Brand',
                    chemin: Routes.cnxBrand,
                    point: ref.watch(nouveauteBrandProvider),
                  ),
                ),
              const CibleVisite(
                nom: 'menu-parametres',
                child: _EntreeMenu(
                  icone: Icons.settings_outlined,
                  libelle: 'Paramètres',
                  chemin: Routes.securite,
                ),
              ),
              if (utilisateur != null)
                CibleVisite(
                  nom: 'menu-visites-guidees',
                  child: _EntreeMenu(
                    icone: Icons.explore_outlined,
                    libelle: 'Visites guidées',
                    surAppui: ref.read(controleurVisitesProvider.notifier).ouvrirListe,
                  ),
                ),
              const _EntreeMenu(
                icone: Icons.menu_book_outlined,
                libelle: 'Documentation',
                chemin: Routes.documentation,
              ),
              const Spacer(),
              const Text(
                'Support au +241 76 40 28 86',
                textAlign: TextAlign.center,
                style: TextStyle(color: _CouleursMenu.texteDiscret, fontSize: 12),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _CouleursMenu.bouton,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    // Police du thème (Inter) : sans elle, le libellé passait en police système.
                    textStyle: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  label: const Text('Se déconnecter'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    ref.read(sessionProvider.notifier).deconnecter();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

abstract final class _CouleursMenu {
  static const trait = Color(0xFF273244);
  static const texteDiscret = Color(0xFF94A3B8);
  static const bouton = Color(0xFF1F2A3C);
  static const pastille = CouleursCnx.primaireVif;
  static const textePastille = Colors.white;
}

// En-tête : photo (ou initiales), « Bonjour, », nom et rôle, croix pour fermer.
class _EnteteUtilisateur extends StatelessWidget {
  const _EnteteUtilisateur(this.utilisateur);

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context) {
    final photo = utilisateur.photoUrl;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: CouleursCnx.fondAvatar,
          foregroundImage: photo != null && photo.isNotEmpty ? NetworkImage(photo) : null,
          child: Text(
            FormatCnx.initiales(utilisateur.nomComplet),
            style: const TextStyle(
              color: CouleursCnx.texteAvatar,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bonjour,',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  utilisateur.nomComplet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _CouleursMenu.texteDiscret, fontSize: 13),
                ),
                if (utilisateur.libelleRole.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    utilisateur.libelleRole,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Fermer le menu',
          visualDensity: VisualDensity.compact,
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded, color: _CouleursMenu.texteDiscret, size: 22),
        ),
      ],
    );
  }
}

class _EntreeMenu extends StatelessWidget {
  const _EntreeMenu({
    required this.icone,
    required this.libelle,
    this.chemin,
    this.surAppui,
    this.pastille,
    this.point = false,
  }) : assert(chemin != null || surAppui != null);

  final IconData icone;
  final String libelle;
  final String? chemin;
  final VoidCallback? surAppui;
  final String? pastille;

  // Simple point vert de nouveauté, sans nombre.
  final bool point;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Navigator.of(context).pop();
        final action = surAppui;
        if (action == null) {
          context.push(chemin!);
        } else {
          action();
        }
      },
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            Icon(icone, size: 22, color: CouleursCnx.texteMenu),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                libelle,
                style: const TextStyle(
                  color: CouleursCnx.texteMenu,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (pastille != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: _CouleursMenu.pastille,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  pastille!,
                  style: const TextStyle(
                    color: _CouleursMenu.textePastille,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (point && pastille == null)
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(right: 6),
                decoration: const BoxDecoration(
                  color: _CouleursMenu.pastille,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
