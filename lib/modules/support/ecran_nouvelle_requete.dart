import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/boutons.dart';
import '../../composants/champ_texte.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fichiers/gestion_fichiers.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import '../pipeline/modeles_pipeline.dart';
import '../pipeline/regles_pipeline.dart';
import 'depot_support.dart';
import 'modeles_support.dart';
import 'regles_support.dart';

// Création d'une requête, comme le tiroir « Nouvelle requête » du site web :
// catégorie puis type du catalogue, projet concerné pour le type « Projet »,
// priorité, objet, description (facultative en catégorie « Classique ») et une
// pièce jointe selon le droit. Ouverte depuis une fiche projet, le projet est présélectionné.
class EcranNouvelleRequete extends ConsumerStatefulWidget {
  const EcranNouvelleRequete({super.key, this.idProjetInitial});

  final int? idProjetInitial;

  @override
  ConsumerState<EcranNouvelleRequete> createState() => _EcranNouvelleRequeteState();
}

class _EcranNouvelleRequeteState extends ConsumerState<EcranNouvelleRequete> {
  final _sujet = TextEditingController();
  final _description = TextEditingController();
  CategorieSupport? _categorie;
  TypeSupport? _type;
  String? _priorite;
  late int? _idProjet = widget.idProjetInitial;
  File? _fichier;
  bool _envoiEnCours = false;
  bool _touche = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    // Après une première tentative, les erreurs disparaissent pendant la saisie.
    for (final controleur in [_sujet, _description]) {
      controleur.addListener(() {
        if (_touche) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _sujet.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesSupportProvider);
    final priorites = ref.watch(prioritesRequeteProvider);

    return Scaffold(
      body: Column(
        children: [
          const Entete(titre: 'Nouvelle requête', avecRetour: true, afficherNotifications: false),
          Expanded(
            child: AffichageAsynchrone(
              valeur: categories,
              surReessai: () => ref.invalidate(categoriesSupportProvider),
              contenu: (categories) => AffichageAsynchrone(
                valeur: priorites,
                surReessai: () => ref.invalidate(prioritesRequeteProvider),
                contenu: (priorites) => _formulaire(categories, priorites),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formulaire(List<CategorieSupport> categories, List<PrioriteRequete> priorites) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final droits = utilisateur == null ? null : DroitsSupport.de(utilisateur);
    final projets = _projetsPossibles(utilisateur?.peut('client.pipeline') ?? false);
    final champProjet = estTypeProjet(_type);
    final descriptionFacultative = _categorie?.code == 'classique';
    String? requis(bool manquant) => _touche && manquant ? 'Ce champ est requis' : null;
    const espace = SizedBox(height: 16);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _Liste<CategorieSupport>(
          libelle: 'Catégorie',
          indication: 'Sélectionner une catégorie',
          valeur: _categorie,
          options: [for (final c in categories) if (c.actif) (valeur: c, libelle: c.libelle)],
          erreur: requis(_categorie == null),
          surChoix: _envoiEnCours
              ? null
              : (categorie) => setState(() {
                    _categorie = categorie;
                    _type = null;
                  }),
        ),
        espace,
        _Liste<TypeSupport>(
          // Nouvelle liste à chaque catégorie, pour repartir sans type choisi.
          key: ValueKey(_categorie?.id),
          libelle: 'Type de requête',
          indication: _categorie == null ? "Choisissez d'abord une catégorie" : 'Sélectionner un type',
          valeur: _type,
          options: [for (final t in _categorie?.types ?? const <TypeSupport>[]) if (t.actif) (valeur: t, libelle: t.libelle)],
          erreur: requis(_type == null),
          surChoix: _envoiEnCours || _categorie == null ? null : (type) => setState(() => _type = type),
        ),
        if (champProjet) ...[
          espace,
          projets.isEmpty
              ? const _Remarque("Vous n'avez aucun projet en cours pour le moment.")
              : _Liste<int>(
                  libelle: 'Projet concerné',
                  indication: 'Sélectionner un projet',
                  valeur: projets.any((p) => p.id == _idProjet) ? _idProjet : null,
                  options: [for (final p in projets) (valeur: p.id, libelle: p.nom)],
                  erreur: requis(!projets.any((p) => p.id == _idProjet)),
                  surChoix: _envoiEnCours ? null : (id) => setState(() => _idProjet = id),
                ),
        ],
        espace,
        _Liste<String>(
          libelle: 'Priorité',
          indication: 'Sélectionner une priorité',
          valeur: _priorite,
          options: [for (final p in priorites) (valeur: p.code, libelle: p.libelle)],
          erreur: requis(_priorite == null),
          surChoix: _envoiEnCours ? null : (code) => setState(() => _priorite = code),
        ),
        espace,
        ChampTexte(
          libelle: 'Objet',
          indication: "Entrer l'objet de la requête",
          controleur: _sujet,
          erreur: requis(_sujet.text.trim().isEmpty),
        ),
        espace,
        ChampTexte(
          libelle: descriptionFacultative ? 'Description (optionnelle)' : 'Description',
          indication: 'Ajouter une description…',
          controleur: _description,
          lignes: 5,
          erreur: requis(!descriptionFacultative && _description.text.trim().isEmpty),
        ),
        if (droits?.joindreCreation ?? false) ...[
          espace,
          _PieceJointe(
            fichier: _fichier,
            surChoix: _envoiEnCours ? null : _choisirFichier,
            surRetrait: _envoiEnCours ? null : () => setState(() => _fichier = null),
          ),
        ],
        if (_erreur != null) ...[espace, BandeauErreur(_erreur!)],
        const SizedBox(height: 24),
        BoutonPrincipal(
          libelle: 'Soumettre',
          icone: Icons.send_rounded,
          enChargement: _envoiEnCours,
          surAppui: () => _soumettre(projets, descriptionFacultative),
        ),
      ],
    );
  }

  // Projets de l'étape Projet du pipeline (plus celui de la fiche d'où l'on vient), avec le Pipeline seulement.
  List<AffairePipeline> _projetsPossibles(bool voitPipeline) {
    if (!voitPipeline) return const [];
    final affaires = ref.watch(affairesProvider).value ?? const <AffairePipeline>[];
    return affaires.where((a) => a.id == widget.idProjetInitial || etapeDe(a) == EtapePipeline.projet).toList();
  }

  Future<void> _choisirFichier() async {
    final choisis = await ref.read(gestionFichiersProvider).choisir();
    if (choisis.isNotEmpty && mounted) setState(() => _fichier = choisis.first);
  }

  Future<void> _soumettre(List<AffairePipeline> projets, bool descriptionFacultative) async {
    setState(() => _touche = true);
    final champProjet = estTypeProjet(_type);
    final projetChoisi = projets.any((p) => p.id == _idProjet) ? _idProjet : null;
    final valide = _type != null &&
        _priorite != null &&
        _sujet.text.trim().isNotEmpty &&
        (descriptionFacultative || _description.text.trim().isNotEmpty) &&
        !(champProjet && projets.isNotEmpty && projetChoisi == null);
    if (!valide || _envoiEnCours) return;

    setState(() {
      _envoiEnCours = true;
      _erreur = null;
    });
    final resultat = await ref.read(depotSupportProvider).creer(
          sujet: _sujet.text,
          idType: _type!.id,
          priorite: _priorite!,
          description: _description.text,
          idProjet: champProjet ? projetChoisi : null,
          fichier: _fichier,
        );
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
    switch (resultat) {
      case Succes():
        ref.invalidate(requetesProvider);
        afficherMessage(context, 'Requête envoyée.');
        context.pop();
      case Echec(:final erreur):
        setState(() => _erreur = erreur.message);
    }
  }
}

// Liste déroulante avec son libellé au-dessus, comme les champs texte.
class _Liste<T> extends StatelessWidget {
  const _Liste({
    super.key,
    required this.libelle,
    required this.indication,
    required this.valeur,
    required this.options,
    required this.surChoix,
    this.erreur,
  });

  final String libelle;
  final String indication;
  final T? valeur;
  final List<({T valeur, String libelle})> options;
  final ValueChanged<T?>? surChoix;
  final String? erreur;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(libelle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CouleursCnx.texteCorps)),
        const SizedBox(height: 6),
        DropdownButtonFormField<T>(
          initialValue: valeur,
          isExpanded: true,
          hint: Text(indication),
          borderRadius: BorderRadius.circular(12),
          decoration: InputDecoration(errorText: erreur),
          items: [
            for (final option in options)
              DropdownMenuItem(value: option.valeur, child: Text(option.libelle, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: surChoix,
        ),
      ],
    );
  }
}

class _PieceJointe extends StatelessWidget {
  const _PieceJointe({required this.fichier, required this.surChoix, required this.surRetrait});

  final File? fichier;
  final VoidCallback? surChoix;
  final VoidCallback? surRetrait;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Pièce jointe', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CouleursCnx.texteCorps)),
        const SizedBox(height: 6),
        if (fichier == null)
          OutlinedButton.icon(
            onPressed: surChoix,
            icon: const Icon(Icons.attach_file_rounded),
            label: const Text('Joindre un fichier'),
            style: OutlinedButton.styleFrom(
              foregroundColor: CouleursCnx.primaire,
              backgroundColor: CouleursCnx.surface,
              minimumSize: const Size.fromHeight(46),
              side: const BorderSide(color: CouleursCnx.bordure),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          )
        else
          InputChip(
            avatar: const Icon(Icons.insert_drive_file_outlined, size: 18),
            label: Text(fichier!.uri.pathSegments.last, overflow: TextOverflow.ellipsis),
            onDeleted: surRetrait,
          ),
      ],
    );
  }
}

class _Remarque extends StatelessWidget {
  const _Remarque(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Projet concerné', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CouleursCnx.texteCorps)),
        const SizedBox(height: 6),
        Text(texte, style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire)),
      ],
    );
  }
}
