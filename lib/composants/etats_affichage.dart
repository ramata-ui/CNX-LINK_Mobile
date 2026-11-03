import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../noyau/theme/couleurs.dart';
import 'boutons.dart';

// Affichages communs pendant le chargement, en cas d'erreur ou de liste vide.

class AffichageChargement extends StatelessWidget {
  const AffichageChargement({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator(color: CouleursCnx.primaire));
  }
}

class AffichageErreur extends StatelessWidget {
  const AffichageErreur({super.key, required this.message, this.surReessai});

  final String message;
  final VoidCallback? surReessai;

  @override
  Widget build(BuildContext context) {
    return _Centre(
      icone: Icons.error_outline_rounded,
      couleurIcone: CouleursCnx.erreur,
      titre: 'Une erreur est survenue',
      texte: message,
      action: surReessai == null
          ? null
          : ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: BoutonSecondaire(libelle: 'Réessayer', icone: Icons.refresh_rounded, surAppui: surReessai),
            ),
    );
  }
}

class AffichageVide extends StatelessWidget {
  const AffichageVide({super.key, required this.titre, this.texte, this.icone = Icons.inbox_outlined});

  final String titre;
  final String? texte;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return _Centre(icone: icone, couleurIcone: CouleursCnx.texteSecondaire, titre: titre, texte: texte);
  }
}

// Choisit l'affichage d'une donnée asynchrone Riverpod : chargement, erreur ou contenu.
class AffichageAsynchrone<T> extends StatelessWidget {
  const AffichageAsynchrone({super.key, required this.valeur, required this.contenu, this.surReessai});

  final AsyncValue<T> valeur;
  final Widget Function(T donnee) contenu;
  final VoidCallback? surReessai;

  @override
  Widget build(BuildContext context) {
    return valeur.when(
      data: contenu,
      loading: () => const AffichageChargement(),
      error: (erreur, _) => AffichageErreur(message: '$erreur', surReessai: surReessai),
    );
  }
}

class _Centre extends StatelessWidget {
  const _Centre({required this.icone, required this.couleurIcone, required this.titre, this.texte, this.action});

  final IconData icone;
  final Color couleurIcone;
  final String titre;
  final String? texte;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 44, color: couleurIcone),
            const SizedBox(height: 12),
            Text(titre, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            if (texte != null) ...[
              const SizedBox(height: 6),
              Text(texte!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: CouleursCnx.texteSecondaire)),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
