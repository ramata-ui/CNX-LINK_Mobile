import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'carte_rendez_vous.dart';
import 'depot_rendez_vous.dart';
import 'modeles_rendez_vous.dart';
import 'pastille_choix.dart';
import 'regles_rendez_vous.dart';

// Historique des rendez-vous, comme le panneau « Historique » du site web :
// passés ou terminés, du plus récent au plus ancien, regroupés par mois, avec
// recherche (objet, membre ou projet) et filtre de statut. Toucher un rendez-vous
// ouvre son détail.
class EcranHistoriqueRendezVous extends ConsumerStatefulWidget {
  const EcranHistoriqueRendezVous({super.key});

  @override
  ConsumerState<EcranHistoriqueRendezVous> createState() => _EcranHistoriqueRendezVousState();
}

class _EcranHistoriqueRendezVousState extends ConsumerState<EcranHistoriqueRendezVous> {
  String _recherche = '';
  FiltreHistorique _filtre = FiltreHistorique.tous;

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final rendezVous = ref.watch(rendezVousProvider);

    return Scaffold(
      backgroundColor: CouleursCnx.surface,
      body: Column(
        children: [
          const Entete(titre: 'Historique', avecRetour: true, afficherNotifications: false),
          Expanded(
            child: utilisateur == null
                ? const AffichageChargement()
                : AffichageAsynchrone(
                    valeur: rendezVous,
                    surReessai: () => ref.invalidate(rendezVousProvider),
                    contenu: (liste) => _contenu(
                      liste
                          .where((r) => estVisiblePour(r, utilisateur.id) && estDansHistorique(r))
                          .toList()
                        ..sort((a, b) => b.debut.compareTo(a.debut)),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _contenu(List<RendezVous> historique) {
    final filtres = historique
        .where((r) => correspondAuFiltreHistorique(r, _filtre))
        .where((r) => correspondALaRechercheHistorique(r, _recherche))
        .toList();
    final parMois = <String, List<RendezVous>>{};
    for (final r in filtres) {
      parMois.putIfAbsent(FormatCnx.moisAnnee(r.debut), () => []).add(r);
    }
    final total = historique.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        Text(
          '$total rendez-vous passé${total > 1 ? 's' : ''} ou terminé${total > 1 ? 's' : ''}, '
          'du plus récent au plus ancien.',
          style: const TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
        ),
        const SizedBox(height: 12),
        _ChampRecherche(surSaisie: (texte) => setState(() => _recherche = texte)),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 8,
            children: [
              for (final filtre in FiltreHistorique.values)
                PastilleChoix(
                  libelle: filtre.libelle,
                  choisie: _filtre == filtre,
                  surAppui: () => setState(() => _filtre = filtre),
                ),
            ],
          ),
        ),
        if (filtres.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Text(
              total == 0
                  ? 'Aucun rendez-vous passé pour le moment.'
                  : 'Aucun rendez-vous ne correspond à cette recherche.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
            ),
          )
        else
          for (final MapEntry(key: mois, value: rendezVousDuMois) in parMois.entries) ...[
            const SizedBox(height: 20),
            Text(
              mois.toUpperCase(),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: CouleursCnx.texteSecondaire,
              ),
            ),
            for (final r in rendezVousDuMois)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _CarteHistorique(
                  rendezVous: r,
                  surAppui: () => context.push(Routes.versDetailRendezVous(r.id)),
                ),
              ),
          ],
      ],
    );
  }
}

class _ChampRecherche extends StatelessWidget {
  const _ChampRecherche({required this.surSaisie});

  final ValueChanged<String> surSaisie;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: surSaisie,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Objet, membre ou projet',
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: const Color(0xFFF1F5F3),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

// Carte d'un rendez-vous passé : objet et statut, date et heure, projet, membres.
class _CarteHistorique extends StatelessWidget {
  const _CarteHistorique({required this.rendezVous, required this.surAppui});

  final RendezVous rendezVous;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    final r = rendezVous;
    final membres = membresRendezVous(r);
    final heure =
        '${r.debut.hour.toString().padLeft(2, '0')}h'
        '${r.debut.minute.toString().padLeft(2, '0')}';
    const discret = TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire);

    return Material(
      color: const Color(0xFFF3F6F4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE8EDEA)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: surAppui,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      r.titre,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PastilleStatutRendezVous(statut: r.statut),
                ],
              ),
              Text(
                '${FormatCnx.jourComplet(r.debut)}, $heure',
                style: const TextStyle(fontSize: 13, color: CouleursCnx.texteCorps),
              ),
              if (r.nomProjet != null)
                _LigneIcone(icone: Icons.folder_open_outlined, texte: r.nomProjet!, style: discret),
              _LigneIcone(
                icone: Icons.group_outlined,
                texte: membres.isEmpty ? 'Aucun membre renseigné' : membres.join(', '),
                style: discret,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LigneIcone extends StatelessWidget {
  const _LigneIcone({required this.icone, required this.texte, required this.style});

  final IconData icone;
  final String texte;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icone, size: 14, color: CouleursCnx.texteSecondaire),
        ),
        const SizedBox(width: 6),
        Expanded(child: Text(texte, style: style)),
      ],
    );
  }
}
