import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../noyau/format/format_cnx.dart';
import '../noyau/navigation/routes.dart';
import '../noyau/session/session.dart';
import '../noyau/session/utilisateur.dart';
import '../noyau/session/utilisateur_connecte.dart';
import '../noyau/theme/couleurs.dart';

// Menu ☰ (maquette « Menu ouvert ») : modules secondaires, regroupés en
// « Pilotage » et « Compte et aide », puis la carte de l'utilisateur connecté.
class MenuLateral extends ConsumerWidget {
  const MenuLateral({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;

    return Drawer(
      width: 232,
      backgroundColor: CouleursCnx.menu,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 8),
                child: Row(
                  children: [
                    Image.asset('assets/images/logo_icone.png', width: 32, height: 32),
                    const SizedBox(width: 10),
                    const Text('CNX Link', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const _TitreSection('PILOTAGE'),
              const _EntreeMenu(icone: Icons.assignment_outlined, libelle: 'Mes demandes', chemin: Routes.mesDemandes),
              const _EntreeMenu(icone: Icons.support_agent_rounded, libelle: 'Requêtes', chemin: Routes.requetes),
              const _EntreeMenu(icone: Icons.campaign_outlined, libelle: 'Annonces', chemin: Routes.annonces),
              const _EntreeMenu(icone: Icons.palette_outlined, libelle: 'CNX Brand', chemin: Routes.cnxBrand),
              const SizedBox(height: 22),
              const _TitreSection('COMPTE ET AIDE'),
              const _EntreeMenu(icone: Icons.settings_outlined, libelle: 'Paramètres', chemin: Routes.securite),
              const Spacer(),
              const Divider(color: Color(0xFF1F2937)),
              if (utilisateur != null) _CarteUtilisateur(utilisateur),
              const SizedBox(height: 8),
              const Text(
                'Support au +241 76 40 28 86',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitreSection extends StatelessWidget {
  const _TitreSection(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      child: Text(
        texte,
        style: const TextStyle(
          color: CouleursCnx.titreSectionMenu,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _EntreeMenu extends StatelessWidget {
  const _EntreeMenu({required this.icone, required this.libelle, required this.chemin});

  final IconData icone;
  final String libelle;
  final String chemin;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        Navigator.of(context).pop();
        context.push(chemin);
      },
      child: SizedBox(
        height: 44,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(icone, size: 20, color: CouleursCnx.texteMenu),
              const SizedBox(width: 12),
              Text(libelle, style: const TextStyle(color: CouleursCnx.texteMenu, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

// Avatar, nom et rôle de l'utilisateur, avec le bouton de déconnexion.
class _CarteUtilisateur extends ConsumerWidget {
  const _CarteUtilisateur(this.utilisateur);

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 0, 0),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: CouleursCnx.fondAvatar,
            child: Text(
              FormatCnx.initiales(utilisateur.nomComplet),
              style: const TextStyle(color: CouleursCnx.texteAvatar, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  utilisateur.nomComplet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                ),
                if (utilisateur.libelleRole.isNotEmpty)
                  Text(
                    utilisateur.libelleRole,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout_rounded, size: 20, color: Color(0xFFCBD5E1)),
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(sessionProvider.notifier).deconnecter();
            },
          ),
        ],
      ),
    );
  }
}
