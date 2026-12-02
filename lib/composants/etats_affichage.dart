import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../noyau/theme/couleurs.dart';
import 'boutons.dart';
import 'linky.dart';
import 'squelette/squelette.dart';

export 'squelette/squelette.dart' show FormeSquelette, Squelette;

// Affichages communs pendant le chargement, en cas d'erreur ou de liste vide.

// Chargement : un squelette à la forme du contenu attendu (liste par défaut).
class AffichageChargement extends StatelessWidget {
  const AffichageChargement({super.key, this.forme = FormeSquelette.liste});

  final FormeSquelette forme;

  @override
  Widget build(BuildContext context) => Squelette(forme: forme);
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
              child: BoutonSecondaire(
                libelle: 'Réessayer',
                icone: Icons.refresh_rounded,
                surAppui: surReessai,
              ),
            ),
    );
  }
}

class AffichageVide extends StatelessWidget {
  const AffichageVide({
    super.key,
    required this.titre,
    this.texte,
    this.icone = Icons.inbox_outlined,
    this.linky,
  });

  final String titre;
  final String? texte;
  final IconData icone;

  // Linky à la place de l'icône (recherche sans résultat : il réfléchit).
  final ExpressionLinky? linky;

  @override
  Widget build(BuildContext context) {
    return _Centre(
      icone: icone,
      couleurIcone: CouleursCnx.texteSecondaire,
      titre: titre,
      texte: texte,
      linky: linky,
    );
  }
}

// Choisit l'affichage d'une donnée asynchrone Riverpod : chargement, erreur ou contenu.
class AffichageAsynchrone<T> extends StatelessWidget {
  const AffichageAsynchrone({
    super.key,
    required this.valeur,
    required this.contenu,
    this.surReessai,
    this.formeChargement = FormeSquelette.liste,
    this.chargement,
  });

  final AsyncValue<T> valeur;
  final Widget Function(T donnee) contenu;
  final VoidCallback? surReessai;
  final FormeSquelette formeChargement;

  // Squelette propre à l'écran, à la place de la forme générique.
  final Widget? chargement;

  @override
  Widget build(BuildContext context) {
    return valeur.when(
      data: contenu,
      loading: () => chargement ?? AffichageChargement(forme: formeChargement),
      error: (erreur, _) => AffichageErreur(message: '$erreur', surReessai: surReessai),
    );
  }
}

class _Centre extends StatelessWidget {
  const _Centre({
    required this.icone,
    required this.couleurIcone,
    required this.titre,
    this.texte,
    this.action,
    this.linky,
  });

  final IconData icone;
  final Color couleurIcone;
  final String titre;
  final String? texte;
  final Widget? action;
  final ExpressionLinky? linky;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (linky != null)
              ImageLinky(linky!, taille: 96)
            else
              Icon(icone, size: 44, color: couleurIcone),
            const SizedBox(height: 12),
            Text(
              titre,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (texte != null) ...[
              const SizedBox(height: 6),
              Text(
                texte!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: CouleursCnx.texteSecondaire),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
