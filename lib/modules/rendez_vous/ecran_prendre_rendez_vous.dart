import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/boutons.dart';
import '../../composants/champ_texte.dart';
import '../../composants/entete.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import 'depot_rendez_vous.dart';
import 'modeles_rendez_vous.dart';
import 'regles_rendez_vous.dart';

// Demande de rendez-vous d'un client, comme la fenêtre « Prendre un rendez-vous » du
// site web : titre, description, lieu (visio CNX-LINK ou présentiel avec adresse),
// créneau par fenêtres de deux semaines et rappels pour un rendez-vous à 24 h ou
// plus. Sans invités : le cabinet approuve la demande en fixant la date. Depuis la
// fiche d'un projet, la demande lui est rattachée.
class EcranPrendreRendezVous extends ConsumerStatefulWidget {
  const EcranPrendreRendezVous({super.key, this.idProjet, this.idReferent});

  final int? idProjet;

  // Référent du projet : ses créneaux sont proposés en priorité (repli serveur sur le pool partagé).
  final int? idReferent;

  @override
  ConsumerState<EcranPrendreRendezVous> createState() => _EcranPrendreRendezVousState();
}

class _EcranPrendreRendezVousState extends ConsumerState<EcranPrendreRendezVous> {
  static const _nombreJours = 14;

  final _titre = TextEditingController();
  final _description = TextEditingController();
  final _adresse = TextEditingController();
  bool _enLigne = true;
  DateTime _debutFenetre = DateUtils.dateOnly(DateTime.now());
  InstanceCreneau? _creneau;
  List<int> _rappels = List.of(rappelsParDefaut);
  bool _envoiEnCours = false;
  bool _touche = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    // Depuis un projet, le titre reprend son nom, comme sur le site web.
    final idProjet = widget.idProjet;
    if (idProjet != null) {
      final nom = ref.read(affaireProvider(idProjet)).value?.nom;
      if (nom != null) _titre.text = 'Rendez-vous — $nom';
    }
    for (final controleur in [_titre, _adresse]) {
      controleur.addListener(() {
        if (_touche) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _titre.dispose();
    _description.dispose();
    _adresse.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    setState(() => _touche = true);
    final creneau = _creneau;
    if (_titre.text.trim().isEmpty ||
        creneau == null ||
        (!_enLigne && _adresse.text.trim().isEmpty) ||
        _envoiEnCours) {
      return;
    }

    setState(() {
      _envoiEnCours = true;
      _erreur = null;
    });
    final resultat = await ref
        .read(depotRendezVousProvider)
        .demander(
          titre: _titre.text,
          description: _description.text,
          creneau: creneau,
          enLigne: _enLigne,
          adresse: _adresse.text,
          rappels: sontRappelsPermis(creneau.debut) ? _rappels : const [],
          idProjet: widget.idProjet,
        );
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
    switch (resultat) {
      case Succes():
        ref.invalidate(rendezVousProvider);
        if (widget.idProjet != null) ref.invalidate(rendezVousProjetProvider(widget.idProjet!));
        afficherMessage(context, "Demande envoyée : en attente d'approbation par le cabinet.");
        context.pop();
      case Echec(:final erreur):
        setState(() => _erreur = erreur.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    String? requis(bool manquant, String message) => _touche && manquant ? message : null;
    const espace = SizedBox(height: 16);
    const styleLibelle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: CouleursCnx.texteCorps,
    );

    return Scaffold(
      body: Column(
        children: [
          const Entete(
            titre: 'Prendre un rendez-vous',
            avecRetour: true,
            afficherNotifications: false,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                ChampTexte(
                  libelle: 'Titre',
                  indication: "Ex. Présentation de l'offre",
                  controleur: _titre,
                  erreur: requis(_titre.text.trim().isEmpty, 'Le titre est obligatoire.'),
                ),
                espace,
                ChampTexte(
                  libelle: 'Description (optionnelle)',
                  controleur: _description,
                  lignes: 3,
                ),
                espace,
                const Text('Lieu', style: styleLibelle),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _BasculeLieu(
                    enLigne: _enLigne,
                    surChoix: (enLigne) => setState(() => _enLigne = enLigne),
                  ),
                ),
                if (_enLigne)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'Visioconférence CNX-LINK, à rejoindre depuis l’application.',
                      style: TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
                    ),
                  ),
                if (!_enLigne) ...[
                  const SizedBox(height: 10),
                  ChampTexte(
                    libelle: 'Adresse',
                    indication: 'Adresse du rendez-vous',
                    controleur: _adresse,
                    erreur: requis(
                      _adresse.text.trim().isEmpty,
                      "L'adresse est obligatoire pour un rendez-vous en présentiel.",
                    ),
                  ),
                ],
                espace,
                const Text('Créneau', style: styleLibelle),
                const SizedBox(height: 6),
                _SelecteurCreneau(
                  idOrganisateur: widget.idReferent,
                  debutFenetre: _debutFenetre,
                  nombreJours: _nombreJours,
                  selection: _creneau,
                  surFenetre: (debut) => setState(() => _debutFenetre = debut),
                  surChoix: (creneau) => setState(() => _creneau = creneau),
                ),
                if (_touche && _creneau == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'Sélectionnez un créneau.',
                      style: TextStyle(fontSize: 12, color: CouleursCnx.erreur),
                    ),
                  ),
                if (sontRappelsPermis(_creneau?.debut)) ...[
                  espace,
                  const Text('Rappels par e-mail', style: styleLibelle),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final minutes in rappelsRapides)
                        FilterChip(
                          label: Text(libelleRappel(minutes)),
                          selected: _rappels.contains(minutes),
                          selectedColor: CouleursCnx.primaireClair,
                          checkmarkColor: CouleursCnx.primaire,
                          onSelected: (coche) => setState(() {
                            _rappels = coche
                                ? [..._rappels, minutes]
                                : _rappels.where((m) => m != minutes).toList();
                          }),
                        ),
                    ],
                  ),
                ],
                if (_erreur != null) ...[espace, BandeauErreur(_erreur!)],
              ],
            ),
          ),
          // Bouton d'envoi fixé en bas, comme sur la maquette.
          Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
            decoration: const BoxDecoration(
              color: CouleursCnx.surface,
              border: Border(top: BorderSide(color: Color(0xFFEEF0F2))),
            ),
            child: BoutonPrincipal(
              libelle: 'Envoyer la demande',
              enChargement: _envoiEnCours,
              surAppui: _envoyer,
            ),
          ),
        ],
      ),
    );
  }
}

// Bascule « En ligne / Présentiel » en pilule grise, comme sur la maquette.
class _BasculeLieu extends StatelessWidget {
  const _BasculeLieu({required this.enLigne, required this.surChoix});

  final bool enLigne;
  final ValueChanged<bool> surChoix;

  @override
  Widget build(BuildContext context) {
    Widget option(String libelle, bool valeur) {
      final choisie = enLigne == valeur;
      return GestureDetector(
        onTap: () => surChoix(valeur),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 110,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: choisie ? CouleursCnx.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: choisie
                ? const [BoxShadow(color: Color(0x14111928), blurRadius: 4, offset: Offset(0, 1))]
                : null,
          ),
          child: Text(
            libelle,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: choisie ? CouleursCnx.texte : const Color(0xFF4B5563),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0F2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('En ligne', true), option('Présentiel', false)],
      ),
    );
  }
}

// Créneaux réservables par fenêtres de deux semaines, regroupés par jour dépliable.
class _SelecteurCreneau extends ConsumerStatefulWidget {
  const _SelecteurCreneau({
    required this.idOrganisateur,
    required this.debutFenetre,
    required this.nombreJours,
    required this.selection,
    required this.surFenetre,
    required this.surChoix,
  });

  final int? idOrganisateur;
  final DateTime debutFenetre;
  final int nombreJours;
  final InstanceCreneau? selection;
  final ValueChanged<DateTime> surFenetre;
  final ValueChanged<InstanceCreneau> surChoix;

  @override
  ConsumerState<_SelecteurCreneau> createState() => _SelecteurCreneauState();
}

class _SelecteurCreneauState extends ConsumerState<_SelecteurCreneau> {
  late Future<Resultat<List<InstanceCreneau>>> _chargement = _charger();
  DateTime? _jourOuvert;

  Future<Resultat<List<InstanceCreneau>>> _charger() => ref
      .read(depotRendezVousProvider)
      .creneaux(
        widget.debutFenetre,
        widget.debutFenetre.add(Duration(days: widget.nombreJours)),
        idOrganisateur: widget.idOrganisateur,
      );

  @override
  void didUpdateWidget(covariant _SelecteurCreneau ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.debutFenetre != widget.debutFenetre) {
      _chargement = _charger();
      _jourOuvert = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final aujourdhui = DateUtils.dateOnly(DateTime.now());
    final peutReculer = widget.debutFenetre.isAfter(aujourdhui);
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final mesRendezVous = ref.watch(rendezVousProvider).value ?? const <RendezVous>[];
    final exclus = utilisateur == null
        ? <DateTime>{}
        : debutsReserves(mesRendezVous, utilisateur.id);
    final fin = widget.debutFenetre.add(Duration(days: widget.nombreJours - 1));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CouleursCnx.bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Deux semaines plus tôt',
                onPressed: peutReculer
                    ? () => widget.surFenetre(
                        widget.debutFenetre.subtract(Duration(days: widget.nombreJours)),
                      )
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  '${FormatCnx.jourMois(widget.debutFenetre)} – ${FormatCnx.jourMois(fin)} ${fin.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                tooltip: 'Deux semaines plus tard',
                onPressed: () =>
                    widget.surFenetre(widget.debutFenetre.add(Duration(days: widget.nombreJours))),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          FutureBuilder(
            future: _chargement,
            builder: (context, instantane) {
              if (!instantane.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator(color: CouleursCnx.primaire)),
                );
              }
              // Un échec revient à ne proposer aucun créneau, comme sur le site web.
              final instances = switch (instantane.data!) {
                Succes(:final donnee) => donnee,
                Echec() => const <InstanceCreneau>[],
              };
              final jours = creneauxParJour(instances, debutsExclus: exclus);
              if (jours.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Aucun créneau disponible sur cette période.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                  ),
                );
              }
              return Column(
                children: [
                  for (final MapEntry(key: jour, value: creneaux) in jours.entries)
                    _jour(jour, creneaux),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _jour(DateTime jour, List<InstanceCreneau> creneaux) {
    bool estChoisi(InstanceCreneau c) =>
        widget.selection?.debut == c.debut && widget.selection?.idCreneau == c.idCreneau;
    final ouvert = _jourOuvert == jour;
    final misEnAvant = ouvert || creneaux.any(estChoisi);

    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEEF0F2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: misEnAvant ? CouleursCnx.primaireClair : CouleursCnx.surface,
            child: InkWell(
              onTap: () => setState(() => _jourOuvert = ouvert ? null : jour),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        FormatCnx.jourComplet(jour).replaceAll(RegExp(r' \d{4}$'), ''),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: misEnAvant ? CouleursCnx.primaire : CouleursCnx.texteCorps,
                        ),
                      ),
                    ),
                    Text(
                      '${creneaux.length} créneau${creneaux.length > 1 ? 'x' : ''}',
                      style: const TextStyle(fontSize: 11.5, color: CouleursCnx.texteSecondaire),
                    ),
                    Icon(
                      ouvert ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                      color: CouleursCnx.texteSecondaire,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (ouvert)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final creneau in creneaux)
                    ChoiceChip(
                      label: Text(FormatCnx.heure(creneau.debut)),
                      selected: estChoisi(creneau),
                      showCheckmark: false,
                      selectedColor: CouleursCnx.primaireClair,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: estChoisi(creneau) ? CouleursCnx.primaire : CouleursCnx.texteCorps,
                      ),
                      side: BorderSide(
                        color: estChoisi(creneau) ? CouleursCnx.primaireVif : CouleursCnx.bordure,
                      ),
                      onSelected: (_) => widget.surChoix(creneau),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
