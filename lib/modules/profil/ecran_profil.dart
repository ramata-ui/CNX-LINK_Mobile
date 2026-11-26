import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/session.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import '../pipeline/regles_pipeline.dart';
import '../support/depot_support.dart';
import '../support/regles_support.dart';
import '../visite_guidee/cible_visite.dart';
import 'modeles_profil.dart';

// Onglet Profil, dans le style du modèle choisi par l'utilisatrice : photo ronde
// avec crayon, nom et e-mail, trois chiffres (requêtes créées, projets, membre
// depuis), complétion du profil, puis un bloc gris avec Mes informations,
// Notifications & sécurité et Se déconnecter.
class EcranProfil extends ConsumerWidget {
  const EcranProfil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(utilisateurConnecteProvider);

    return ColoredBox(
      color: CouleursCnx.surface,
      child: Column(
        children: [
          const Entete(titre: 'Mon profil'),
          Expanded(
            child: AffichageAsynchrone(
              formeChargement: FormeSquelette.fiche,
              valeur: utilisateur,
              surReessai: () => ref.invalidate(utilisateurConnecteProvider),
              contenu: (u) {
                if (u == null) return const AffichageChargement(forme: FormeSquelette.fiche);
                return RefreshIndicator(
                  color: CouleursCnx.primaire,
                  onRefresh: () async {
                    ref.invalidate(requetesProvider);
                    ref.invalidate(affairesProvider);
                    await ref.read(utilisateurConnecteProvider.notifier).recharger();
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                    children: [
                      CibleVisite(
                        nom: 'profil-identite',
                        child: _Identite(utilisateur: u),
                      ),
                      const SizedBox(height: 22),
                      _Chiffres(utilisateur: u),
                      if (u.completionProfil != null) ...[
                        const SizedBox(height: 20),
                        _Completion(utilisateur: u),
                      ],
                      const SizedBox(height: 22),
                      CibleVisite(
                        nom: 'profil-actions',
                        child: _Menu(
                          entrees: const [
                            (
                              libelle: 'Mes informations',
                              icone: Icons.person_rounded,
                              chemin: Routes.mesInformations,
                            ),
                            (
                              libelle: 'Notifications & sécurité',
                              icone: Icons.notifications_rounded,
                              chemin: Routes.securite,
                            ),
                          ],
                          surDeconnexion: () => ref.read(sessionProvider.notifier).deconnecter(),
                        ),
                      ),
                    ],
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

// Photo ronde avec le crayon de modification, nom et e-mail, comme le modèle.
class _Identite extends StatelessWidget {
  const _Identite({required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context) {
    final u = utilisateur;
    final fonction = ValeursProfil.de(u).fonction.trim();
    final role = u.libelleRole.trim();
    final sousTitre = [
      if (role.isNotEmpty) role,
      if (fonction.isNotEmpty && fonction != role) fonction,
      if (u.organisation.isNotEmpty) u.organisation,
    ].join(' · ');
    final initiales = Center(
      child: Text(
        FormatCnx.initiales(u.nomComplet),
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: CouleursCnx.texteAvatar,
        ),
      ),
    );

    return Column(
      children: [
        GestureDetector(
          onTap: () => context.push(Routes.mesInformations),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 96,
                height: 96,
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(
                  color: CouleursCnx.fondAvatar,
                  shape: BoxShape.circle,
                ),
                child: u.photoUrl == null
                    ? initiales
                    : Image.network(
                        u.photoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => initiales,
                      ),
              ),
              Positioned(
                right: 0,
                bottom: 2,
                child: Tooltip(
                  message: 'Modifier mes informations',
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: CouleursCnx.primaire,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                    ),
                    child: const Icon(Icons.edit_rounded, size: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          u.nomComplet,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          u.email,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: CouleursCnx.texteSecondaire),
        ),
        if (sousTitre.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            sousTitre,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF8D97A5)),
          ),
        ],
      ],
    );
  }
}

// Trois chiffres, chacun sous une petite icône teintée.
class _Chiffres extends ConsumerWidget {
  const _Chiffres({required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = utilisateur;
    // Compté ici, l'API n'a pas de total : requêtes créées par le compte, affaires à l'étape Projet.
    final requetes = u.peut('client.support')
        ? ref.watch(requetesProvider).value?.where((r) => estDeMoi(r, u)).length
        : null;
    // Seulement l'étape Projet : opportunités et offres ne sont pas des projets.
    final projets = u.peut('client.pipeline')
        ? ref.watch(affairesProvider).value?.where((a) => etapeDe(a) == EtapePipeline.projet).length
        : null;
    final depuis = u.creeLe == null
        ? '—'
        : '${u.creeLe!.month.toString().padLeft(2, '0')}/${u.creeLe!.year}';

    return Row(
      children: [
        _Chiffre(
          icone: Icons.support_agent_rounded,
          couleur: const Color(0xFFB4531F),
          valeur: requetes == null ? '—' : '$requetes',
          libelle: 'Requêtes',
        ),
        _Chiffre(
          icone: Icons.work_rounded,
          couleur: CouleursCnx.primaireVif,
          valeur: projets == null ? '—' : '$projets',
          libelle: 'Projets',
        ),
        _Chiffre(
          icone: Icons.event_available_rounded,
          couleur: const Color(0xFF3B4BB8),
          valeur: depuis,
          libelle: 'Membre depuis',
        ),
      ],
    );
  }
}

class _Chiffre extends StatelessWidget {
  const _Chiffre({
    required this.icone,
    required this.couleur,
    required this.valeur,
    required this.libelle,
  });

  final IconData icone;
  final Color couleur;
  final String valeur;
  final String libelle;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: couleur.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icone, size: 19, color: couleur),
        ),
        const SizedBox(height: 8),
        Text(valeur, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 1),
        // Sur une seule ligne : réduit si la place manque plutôt que de passer à la ligne.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            libelle,
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
          ),
        ),
      ],
    ),
  );
}

// Jauge de complétion, avec les champs qui manquent.
class _Completion extends StatelessWidget {
  const _Completion({required this.utilisateur});

  final Utilisateur utilisateur;

  // Comme la jauge du site web : vert dès 80 %, orange dès 50 %, rouge en dessous.
  static Color _couleur(int pourcentage) => pourcentage >= 80
      ? CouleursCnx.primaireVif
      : pourcentage >= 50
      ? const Color(0xFFB4531F)
      : const Color(0xFFB53434);

  @override
  Widget build(BuildContext context) {
    final completion = utilisateur.completionProfil!;
    final manquants = utilisateur.champsManquants;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Profil complété',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: CouleursCnx.texteSecondaire,
                ),
              ),
            ),
            Text(
              '$completion %',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _couleur(completion),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: completion.clamp(0, 100) / 100,
            minHeight: 6,
            backgroundColor: const Color(0xFFEEF0F2),
            color: _couleur(completion),
          ),
        ),
        if (completion < 100 && manquants.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'À compléter : ${manquants.map((c) => libellesChampsCompletion[c] ?? c).join(', ')}',
            style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
          ),
        ],
      ],
    );
  }
}

// Bloc gris arrondi : une icône, le libellé et une flèche par entrée, comme le modèle.
class _Menu extends StatelessWidget {
  const _Menu({required this.entrees, required this.surDeconnexion});

  final List<({String libelle, IconData icone, String chemin})> entrees;
  final VoidCallback surDeconnexion;

  @override
  Widget build(BuildContext context) {
    Widget ligne({
      required String libelle,
      required IconData icone,
      required VoidCallback surAppui,
      Key? key,
      Color couleur = CouleursCnx.texte,
      bool fleche = true,
    }) => InkWell(
      key: key,
      onTap: surAppui,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Icon(
              icone,
              size: 21,
              color: couleur == CouleursCnx.texte ? const Color(0xFF1F2A3C) : couleur,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                libelle,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: couleur),
              ),
            ),
            if (fleche) const Icon(Icons.chevron_right_rounded, color: Color(0xFF1F2A3C)),
          ],
        ),
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F8),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (final entree in entrees)
            ligne(
              libelle: entree.libelle,
              icone: entree.icone,
              surAppui: () => context.push(entree.chemin),
            ),
          ligne(
            libelle: 'Se déconnecter',
            icone: Icons.logout_rounded,
            couleur: CouleursCnx.erreur,
            fleche: false,
            surAppui: surDeconnexion,
          ),
        ],
      ),
    );
  }
}
