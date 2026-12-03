import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/champ_texte.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/theme/couleurs.dart';
import '../support/depot_support.dart';
import '../support/modeles_support.dart';
import 'demande_requete.dart';
import 'depot_mes_demandes.dart';
import 'ecran_demande_envoyee.dart';
import 'modeles_mes_demandes.dart';
import 'regles_mes_demandes.dart';
import 'widgets/elements_mes_demandes.dart';

// « Faire une demande » sur une offre (maquette « 38 ») : feuille rapide qui
// envoie la même requête pré-remplie que le formulaire complet (offre et
// domaine joints), avec la priorité et le message modifiables. « Ouvrir le
// formulaire complet » garde le formulaire de nouvelle requête.
Future<void> ouvrirDemandeOffre(
  BuildContext context,
  WidgetRef ref,
  DomaineCapacite domaine,
  OffreCapacite offre,
) async {
  final demande = demandeOffre(domaine, offre);
  final issue = await showModalBottomSheet<_IssueFeuille>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FeuilleDemandeOffre(domaine: domaine, offre: offre, demande: demande),
  );
  if (issue == null || !context.mounted) return;
  switch (issue) {
    case _FormulaireComplet(:final demande):
      await demander(context, ref, demande);
    case _Envoyee(:final priorite, :final idRequete):
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => EcranDemandeEnvoyee(
            offre: offre.libelle,
            domaine: domaine.nom,
            priorite: priorite,
            idRequete: idRequete,
          ),
        ),
      );
  }
}

sealed class _IssueFeuille {
  const _IssueFeuille();
}

class _Envoyee extends _IssueFeuille {
  const _Envoyee(this.priorite, this.idRequete);

  final String priorite;
  final int? idRequete;
}

class _FormulaireComplet extends _IssueFeuille {
  const _FormulaireComplet(this.demande);

  final PreRemplissageRequete demande;
}

class _FeuilleDemandeOffre extends ConsumerStatefulWidget {
  const _FeuilleDemandeOffre({required this.domaine, required this.offre, required this.demande});

  final DomaineCapacite domaine;
  final OffreCapacite offre;
  final PreRemplissageRequete demande;

  @override
  ConsumerState<_FeuilleDemandeOffre> createState() => _FeuilleDemandeOffreState();
}

class _FeuilleDemandeOffreState extends ConsumerState<_FeuilleDemandeOffre> {
  late final _message = TextEditingController(text: widget.demande.description ?? '');
  String? _priorite;
  bool _envoiEnCours = false;
  String? _erreur;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  // Le formulaire complet reprend la priorité et le message modifiés.
  void _formulaireComplet(List<PrioriteRequete> priorites) {
    final libelle = priorites.where((p) => p.code == _priorite).firstOrNull?.libelle;
    final d = widget.demande;
    Navigator.of(context).pop(
      _FormulaireComplet(
        PreRemplissageRequete(
          sujet: d.sujet,
          type: d.type,
          priorite: libelle ?? d.priorite,
          description: _message.text,
          idOffre: d.idOffre,
          idDomaine: d.idDomaine,
          cible: d.cible,
        ),
      ),
    );
  }

  Future<void> _envoyer(TypeSupport type, List<PrioriteRequete> priorites) async {
    final priorite = _priorite;
    if (_envoiEnCours || priorite == null) return;
    if (_message.text.trim().isEmpty) {
      setState(() => _erreur = 'Le message est requis.');
      return;
    }
    setState(() {
      _envoiEnCours = true;
      _erreur = null;
    });
    final d = widget.demande;
    final resultat = await ref
        .read(depotSupportProvider)
        .creer(
          sujet: d.sujet ?? '',
          idType: type.id,
          priorite: priorite,
          description: _message.text,
          idOffre: d.idOffre,
          idDomaine: d.idDomaine,
        );
    if (!mounted) return;
    switch (resultat) {
      case Succes(donnee: final idRequete):
        ref.invalidate(requetesProvider);
        ref.invalidate(catalogueCapacitesProvider);
        final libelle = priorites.where((p) => p.code == priorite).firstOrNull?.libelle;
        Navigator.of(context).pop(_Envoyee(libelle ?? priorite, idRequete));
      case Echec(:final erreur):
        setState(() {
          _envoiEnCours = false;
          _erreur = erreur.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesSupportProvider);
    final priorites = ref.watch(prioritesRequeteProvider);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        margin: const EdgeInsets.all(10),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Fermer',
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(backgroundColor: CouleursDemandes.gris),
                  icon: const Icon(Icons.close_rounded, size: 19),
                ),
              ),
              const Text(
                'Demander cette offre',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600, letterSpacing: -0.3),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.domaine.nom} · ${widget.offre.libelle}',
                style: const TextStyle(fontSize: 15, color: CouleursDemandes.secondaire),
              ),
              const SizedBox(height: 16),
              switch ((categories, priorites)) {
                (AsyncData(value: final c), AsyncData(value: final p)) => _corps(c, p),
                (AsyncError(), _) || (_, AsyncError()) => _sansDemandeRapide(
                  'Le catalogue des requêtes ne se charge pas. Passez par le formulaire complet.',
                  const [],
                ),
                _ => const SizedBox(
                  height: 160,
                  child: AffichageChargement(forme: FormeSquelette.fiche),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }

  Widget _corps(List<CategorieSupport> categories, List<PrioriteRequete> priorites) {
    final type = typeDemandeRapide(categories, widget.demande);
    if (type == null || priorites.isEmpty) {
      return _sansDemandeRapide(
        'Cette demande se fait avec le formulaire complet de nouvelle requête.',
        priorites,
      );
    }
    _priorite ??= prioriteParDefaut(priorites, widget.demande.priorite);
    const libelle = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Priorité', style: libelle),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in priorites)
              _PucePriorite(
                libelle: p.libelle,
                choisie: p.code == _priorite,
                surAppui: _envoiEnCours ? null : () => setState(() => _priorite = p.code),
              ),
          ],
        ),
        const SizedBox(height: 16),
        ChampTexte(
          libelle: 'Message (modifiable)',
          controleur: _message,
          lignes: 4,
          doux: true,
          erreur: _erreur,
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              flex: 10,
              child: _Bouton(
                libelle: 'Annuler',
                surAppui: _envoiEnCours ? null : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 13,
              child: _Bouton(
                libelle: 'Envoyer la demande',
                plein: true,
                enChargement: _envoiEnCours,
                surAppui: () => _envoyer(type, priorites),
              ),
            ),
          ],
        ),
        TextButton(
          onPressed: _envoiEnCours ? null : () => _formulaireComplet(priorites),
          style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire),
          child: const Text(
            'Ouvrir le formulaire complet',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _sansDemandeRapide(String texte, List<PrioriteRequete> priorites) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(texte, style: const TextStyle(fontSize: 14, color: CouleursDemandes.secondaire)),
      const SizedBox(height: 16),
      _Bouton(
        libelle: 'Ouvrir le formulaire complet',
        plein: true,
        surAppui: () => _formulaireComplet(priorites),
      ),
    ],
  );
}

class _PucePriorite extends StatelessWidget {
  const _PucePriorite({required this.libelle, required this.choisie, required this.surAppui});

  final String libelle;
  final bool choisie;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: choisie,
      button: true,
      child: Material(
        color: choisie ? CouleursCnx.primaire : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: choisie ? CouleursCnx.primaire : CouleursDemandes.bordure),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: surAppui,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Text(
              libelle,
              style: TextStyle(fontSize: 14, color: choisie ? Colors.white : CouleursCnx.texte),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bouton extends StatelessWidget {
  const _Bouton({
    required this.libelle,
    required this.surAppui,
    this.plein = false,
    this.enChargement = false,
  });

  final String libelle;
  final VoidCallback? surAppui;
  final bool plein;
  final bool enChargement;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: enChargement ? null : surAppui,
        style: FilledButton.styleFrom(
          backgroundColor: plein ? CouleursCnx.primaire : CouleursDemandes.gris,
          foregroundColor: plein ? Colors.white : CouleursCnx.texte,
          disabledBackgroundColor: plein ? CouleursCnx.primaire : CouleursDemandes.gris,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: TextStyle(fontSize: 15, fontWeight: plein ? FontWeight.w600 : FontWeight.w500),
        ),
        child: enChargement
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Text(libelle, textAlign: TextAlign.center),
      ),
    );
  }
}
