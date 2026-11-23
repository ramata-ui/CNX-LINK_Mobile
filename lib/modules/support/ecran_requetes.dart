import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/defilement.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/linky.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../visite_guidee/cible_visite.dart';
import 'carte_requete.dart';
import 'depot_support.dart';
import 'liste_conversations.dart';
import 'modeles_support.dart';
import 'regles_support.dart';

// Requêtes (module Support du site web) : un onglet par privilège (soumises, reçues,
// en attente, CNXONE), recherche et filtre par statut, puis la messagerie (vue par
// défaut, comme sur le site web) ou la liste en cartes. Le bouton « + » suit le droit
// de création ; un ticket CNXONE n'arrive que par l'assistant, il n'a donc pas de bouton.
class EcranRequetes extends ConsumerStatefulWidget {
  const EcranRequetes({super.key, this.ongletInitial});

  // Onglet ouvert d'office (« En attente » depuis la carte du tableau de bord), s'il est visible.
  final OngletRequetes? ongletInitial;

  @override
  ConsumerState<EcranRequetes> createState() => _EcranRequetesState();
}

class _EcranRequetesState extends ConsumerState<EcranRequetes> {
  late OngletRequetes? _onglet = widget.ongletInitial;
  String? _statut;
  String _recherche = '';

  // Vue Messagerie (une requête = une conversation) ou Liste ; Messagerie par défaut avec son droit.
  bool _messagerie = true;

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final requetes = ref.watch(requetesProvider);

    return Scaffold(
      body: Column(
        children: [
          const Entete(titre: 'Requêtes', avecRetour: true),
          Expanded(
            child: utilisateur == null
                ? const AffichageChargement()
                : AffichageAsynchrone(
                    valeur: requetes,
                    surReessai: () => ref.invalidate(requetesProvider),
                    contenu: (liste) => _contenu(liste, utilisateur),
                  ),
          ),
        ],
      ),
      floatingActionButton: _boutonNouvelle(utilisateur),
    );
  }

  Widget? _boutonNouvelle(Utilisateur? utilisateur) {
    if (utilisateur == null ||
        !DroitsSupport.de(utilisateur).creer ||
        _onglet == OngletRequetes.cnxone) {
      return null;
    }
    return CibleVisite(
      nom: 'nouvelle-requete',
      child: FloatingActionButton(
        onPressed: () => context.push(Routes.nouvelleRequete),
        tooltip: 'Nouvelle requête',
        backgroundColor: CouleursCnx.primaire,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }

  Widget _contenu(List<RequeteSupport> liste, Utilisateur utilisateur) {
    final droits = DroitsSupport.de(utilisateur);
    final classees = classerRequetes(liste, utilisateur, droits);
    if (classees.isEmpty) {
      return const AffichageVide(
        titre: 'Requêtes indisponibles',
        texte: "Votre compte n'a accès à aucune liste de requêtes.",
      );
    }
    final onglet = classees.containsKey(_onglet) ? _onglet! : classees.keys.first;
    final avecStatut = onglet != OngletRequetes.attente;
    final affichees = filtrerRequetes(
      classees[onglet]!,
      recherche: _recherche,
      statut: avecStatut ? _statut : null,
    );
    // Les tickets CNXONE se lisent en liste, comme sur le site web.
    final avecBascule = droits.voirMessagerie && onglet != OngletRequetes.cnxone;
    final messagerie = avecBascule && _messagerie;

    return Column(
      children: [
        if (classees.length > 1)
          CibleVisite(
            nom: 'onglets-requetes',
            child: _BarreOnglets(
              onglets: classees.keys.toList(),
              actuel: onglet,
              comptes: {for (final entree in classees.entries) entree.key: entree.value.length},
              surChoix: (choisi) => setState(() {
                _onglet = choisi;
                _statut = null;
              }),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            color: CouleursCnx.primaire,
            onRefresh: () => ref.refresh(requetesProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                TextField(
                  onChanged: (texte) => setState(() => _recherche = texte),
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    hintText: 'Rechercher une requête',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                if (avecBascule) ...[
                  const SizedBox(height: 10),
                  BasculeVueRequetes(
                    messagerie: messagerie,
                    surChoix: (choix) => setState(() => _messagerie = choix),
                  ),
                ],
                if (avecStatut) ...[
                  const SizedBox(height: 10),
                  _FiltreStatuts(
                    statut: _statut,
                    surChoix: (statut) => setState(() => _statut = statut),
                  ),
                ],
                const SizedBox(height: 12),
                if (affichees.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    // Comme la recherche du site web : Linky réfléchit quand la saisie ne trouve rien.
                    child: _recherche.trim().isNotEmpty
                        ? AffichageVide(
                            linky: ExpressionLinky.reflechit,
                            titre: 'Aucun résultat',
                            texte: 'Aucune correspondance pour « ${_recherche.trim()} ».',
                          )
                        : AffichageVide(
                            icone: Icons.support_agent_rounded,
                            titre: 'Aucune requête',
                            texte: _statut != null
                                ? 'Aucune requête ne correspond à ces filtres.'
                                : _texteVide(onglet),
                          ),
                  )
                else if (messagerie)
                  ListeConversations(
                    requetes: affichees,
                    surAppui: (requete) => context.push(Routes.versMessagerieRequete(requete.id)),
                  )
                else
                  for (final requete in affichees) ...[
                    CarteRequete(
                      requete: requete,
                      afficherAuteur:
                          onglet != OngletRequetes.soumises || !estDeMoi(requete, utilisateur),
                      // Une requête annulée ne s'ouvre pas, comme sur le site web.
                      surAppui: requete.statut == 'cancelled' || !droits.ouvrirDetail
                          ? null
                          : () => context.push(Routes.versConversation(requete.id)),
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _texteVide(OngletRequetes onglet) => switch (onglet) {
    OngletRequetes.soumises => 'Aucune requête soumise.',
    OngletRequetes.recues => 'Aucune requête reçue.',
    OngletRequetes.attente => 'Aucune requête en attente.',
    OngletRequetes.cnxone => 'Aucun ticket CNXONE.',
  };
}

class _BarreOnglets extends StatelessWidget {
  const _BarreOnglets({
    required this.onglets,
    required this.actuel,
    required this.comptes,
    required this.surChoix,
  });

  final List<OngletRequetes> onglets;
  final OngletRequetes actuel;
  final Map<OngletRequetes, int> comptes;
  final ValueChanged<OngletRequetes> surChoix;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CouleursCnx.surface,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final onglet in onglets)
              ElementDefilant(
                constructeur: (reveler) => InkWell(
                  onTap: () {
                    reveler();
                    surChoix(onglet);
                  },
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: onglet == actuel ? CouleursCnx.primaireVif : CouleursCnx.bordure,
                          width: onglet == actuel ? 2.5 : 1,
                        ),
                      ),
                    ),
                    child: Text(
                      '${onglet.libelle} ${comptes[onglet]}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: onglet == actuel ? CouleursCnx.texte : CouleursCnx.texteSecondaire,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Pastilles « Tous », « En attente », « Approuvé »… dans l'ordre du cycle.
class _FiltreStatuts extends StatelessWidget {
  const _FiltreStatuts({required this.statut, required this.surChoix});

  final String? statut;
  final ValueChanged<String?> surChoix;

  @override
  Widget build(BuildContext context) {
    Widget pastille(String libelle, String? valeur) {
      final actif = statut == valeur;
      return ElementDefilant(
        constructeur: (reveler) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(libelle),
            selected: actif,
            showCheckmark: false,
            onSelected: (_) {
              reveler();
              surChoix(valeur);
            },
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: actif ? Colors.white : CouleursCnx.texte,
            ),
            selectedColor: CouleursCnx.texte,
            backgroundColor: CouleursCnx.surface,
            side: BorderSide(color: actif ? CouleursCnx.texte : CouleursCnx.bordure),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          pastille('Tous', null),
          for (final valeur in ordreStatuts) pastille(libelleStatut(valeur), valeur),
        ],
      ),
    );
  }
}
