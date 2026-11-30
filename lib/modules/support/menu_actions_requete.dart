import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_support.dart';
import 'fenetres_requete.dart';
import 'modeles_support.dart';
import 'regles_support.dart';

enum _Action { approuver, rejeter, traiter, annuler, rouvrir }

// Bouton rond « ⋮ » de l'en-tête de la conversation, comme le menu de la messagerie
// du site web : seules les actions permises au compte sur cette requête y figurent.
class MenuActionsRequete extends ConsumerStatefulWidget {
  const MenuActionsRequete({super.key, required this.requete, required this.moi});

  final RequeteSupport requete;
  final Utilisateur moi;

  @override
  ConsumerState<MenuActionsRequete> createState() => _MenuActionsRequeteState();
}

class _MenuActionsRequeteState extends ConsumerState<MenuActionsRequete> {
  bool _enCours = false;

  int get _id => widget.requete.id;

  Future<void> _choisir(_Action action) async {
    switch (action) {
      case _Action.approuver:
        await _executer((d) => d.approuver(_id), 'Requête approuvée.');
      case _Action.rejeter:
        final motif = await demanderMotifRejet(context);
        if (motif != null) await _executer((d) => d.rejeter(_id, motif), 'Requête rejetée.');
      case _Action.traiter:
        final note = await demanderNoteTraitement(context);
        if (note != null) {
          await _executer((d) => d.traiter(_id, note), 'Requête marquée comme traitée.');
        }
      case _Action.annuler:
        if (await confirmerAnnulationRequete(context)) {
          await _executer((d) => d.annuler(_id), 'Requête annulée.');
        }
      case _Action.rouvrir:
        await _executer((d) => d.rouvrir(_id), 'Requête rouverte : elle repasse « En attente ».');
    }
  }

  // Exécute l'action, affiche son résultat et relit la requête et la liste.
  Future<void> _executer(
    Future<Resultat<void>> Function(DepotSupport depot) appel,
    String succes,
  ) async {
    if (!mounted) return;
    setState(() => _enCours = true);
    final resultat = await appel(ref.read(depotSupportProvider));
    if (!mounted) return;
    setState(() => _enCours = false);
    switch (resultat) {
      case Succes():
        afficherMessage(context, succes);
        ref.invalidate(requeteProvider(_id));
        ref.invalidate(commentairesRequeteProvider(_id));
        ref.invalidate(requetesProvider);
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = actionsRequete(widget.requete, widget.moi);
    if (actions.aucune) return const SizedBox.shrink();
    if (_enCours) {
      return const SizedBox(
        width: 44,
        height: 44,
        child: Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(strokeWidth: 2.5, color: CouleursCnx.primaire),
        ),
      );
    }
    return PopupMenuButton<_Action>(
      tooltip: 'Actions',
      onSelected: _choisir,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (_) => [
        if (actions.moderer) ...[
          _element(_Action.approuver, 'Approuver', Icons.check_rounded),
          _element(_Action.rejeter, 'Rejeter', Icons.close_rounded, danger: true),
        ],
        if (actions.traiter)
          _element(_Action.traiter, 'Marquer comme traitée', Icons.task_alt_rounded),
        if (actions.rouvrir) _element(_Action.rouvrir, 'Rouvrir la requête', Icons.replay_rounded),
        if (actions.annuler)
          _element(_Action.annuler, 'Annuler la requête', Icons.cancel_outlined, danger: true),
      ],
      child: const _RondTroisPoints(),
    );
  }

  PopupMenuItem<_Action> _element(
    _Action action,
    String libelle,
    IconData icone, {
    bool danger = false,
  }) {
    final couleur = danger ? CouleursCnx.erreur : CouleursCnx.texte;
    return PopupMenuItem(
      value: action,
      child: Row(
        children: [
          Icon(icone, size: 20, color: couleur),
          const SizedBox(width: 12),
          Text(libelle, style: TextStyle(fontSize: 14, color: couleur)),
        ],
      ),
    );
  }
}

// Même rond gris que les boutons de l'en-tête.
class _RondTroisPoints extends StatelessWidget {
  const _RondTroisPoints();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(color: CouleursCnx.fondBoutonRond, shape: BoxShape.circle),
      child: const Icon(Icons.more_vert_rounded, size: 22, color: CouleursCnx.texte),
    );
  }
}
