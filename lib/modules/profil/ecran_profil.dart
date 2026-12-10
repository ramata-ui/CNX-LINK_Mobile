import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/session.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import '../support/depot_support.dart';
import '../visite_guidee/cible_visite.dart';
import 'widgets/chiffres_profil.dart';
import 'widgets/identite_profil.dart';

// Onglet Profil (maquette « 25 · Mon profil ») : fond dégradé vert en haut, photo
// ronde avec l'appareil photo (caméra ou galerie, envoi direct), nom et poste,
// trois tuiles (requêtes, projets, membre depuis), complétion, puis « Mon compte »
// (Mes informations, Notifications & sécurité) et Se déconnecter à part.
class EcranProfil extends ConsumerWidget {
  const EcranProfil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(utilisateurConnecteProvider);

    return ColoredBox(
      color: const Color(0xFFF4F6F5),
      child: Column(
        children: [
          // Pas de cloche des notifications sur le profil.
          const Entete(titre: 'Mon profil', afficherNotifications: false),
          Expanded(
            child: AffichageAsynchrone(
              formeChargement: FormeSquelette.fiche,
              valeur: utilisateur,
              surReessai: () => ref.invalidate(utilisateurConnecteProvider),
              contenu: (u) {
                if (u == null) return const AffichageChargement(forme: FormeSquelette.fiche);
                return DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment(0, -0.3),
                      colors: [Color(0xFFCDEBDB), Color(0xFFF4F6F5)],
                    ),
                  ),
                  child: RefreshIndicator(
                    color: CouleursCnx.primaire,
                    onRefresh: () async {
                      ref.invalidate(requetesProvider);
                      ref.invalidate(affairesProvider);
                      await ref.read(utilisateurConnecteProvider.notifier).recharger();
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                      children: [
                        CibleVisite(
                          nom: 'profil-identite',
                          child: IdentiteProfil(utilisateur: u),
                        ),
                        const SizedBox(height: 18),
                        ChiffresProfil(utilisateur: u),
                        if (u.completionProfil != null) ...[
                          const SizedBox(height: 10),
                          CompletionProfil(utilisateur: u),
                        ],
                        const Padding(
                          padding: EdgeInsets.fromLTRB(2, 18, 2, 8),
                          child: Text(
                            'Mon compte',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                        ),
                        CibleVisite(
                          nom: 'profil-actions',
                          child: _Menu(
                            surDeconnexion: () => ref.read(sessionProvider.notifier).deconnecter(),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Carte blanche « Mon compte », puis une carte à part pour se déconnecter.
class _Menu extends StatelessWidget {
  const _Menu({required this.surDeconnexion});

  final VoidCallback surDeconnexion;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _Carte(
          children: [
            _Ligne(
              libelle: 'Mes informations',
              icone: Icons.person_outline_rounded,
              surAppui: () => context.push(Routes.mesInformations),
            ),
            const Divider(height: 1, indent: 14, endIndent: 14, color: Color(0xFFEEF0F3)),
            _Ligne(
              libelle: 'Notifications & sécurité',
              icone: Icons.shield_outlined,
              surAppui: () => context.push(Routes.securite),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _Carte(
          children: [
            _Ligne(
              libelle: 'Se déconnecter',
              icone: Icons.logout_rounded,
              couleur: CouleursCnx.erreur,
              fleche: false,
              surAppui: surDeconnexion,
            ),
          ],
        ),
      ],
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(children: children),
    ),
  );
}

class _Ligne extends StatelessWidget {
  const _Ligne({
    required this.libelle,
    required this.icone,
    required this.surAppui,
    this.couleur = CouleursCnx.texte,
    this.fleche = true,
  });

  final String libelle;
  final IconData icone;
  final VoidCallback surAppui;
  final Color couleur;
  final bool fleche;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: surAppui,
    child: Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(color: Color(0xFFF4F6F5), shape: BoxShape.circle),
            child: Icon(icone, size: 19, color: couleur),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              libelle,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: couleur),
            ),
          ),
          if (fleche) const Icon(Icons.chevron_right_rounded, color: Color(0xFF8A92A6)),
        ],
      ),
    ),
  );
}
