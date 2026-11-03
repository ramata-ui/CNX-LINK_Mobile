import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../noyau/navigation/routes.dart';
import '../noyau/theme/couleurs.dart';

// Menu ☰ (maquette « Menu ouvert ») : modules secondaires, regroupés en
// « Pilotage » et « Compte et aide ». La carte de l'utilisateur sera ajoutée
// avec le module authentification, quand le profil connecté sera disponible.
class MenuLateral extends StatelessWidget {
  const MenuLateral({super.key});

  @override
  Widget build(BuildContext context) {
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
