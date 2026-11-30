import 'package:flutter/material.dart';

import '../noyau/theme/couleurs.dart';

// Bouton vert plein (« Se connecter », « Envoyer »…), avec un état de chargement.
class BoutonPrincipal extends StatelessWidget {
  const BoutonPrincipal({
    super.key,
    required this.libelle,
    required this.surAppui,
    this.enChargement = false,
    this.icone,
  });

  final String libelle;
  final VoidCallback? surAppui;
  final bool enChargement;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: FilledButton(
        onPressed: enChargement ? null : surAppui,
        style: FilledButton.styleFrom(
          backgroundColor: CouleursCnx.primaire,
          foregroundColor: Colors.white,
          disabledBackgroundColor: CouleursCnx.primaire.withValues(alpha: 0.5),
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: enChargement
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
              )
            : _ContenuBouton(libelle: libelle, icone: icone),
      ),
    );
  }
}

// Bouton blanc bordé (« Demander un accès », « Annuler »…).
class BoutonSecondaire extends StatelessWidget {
  const BoutonSecondaire({super.key, required this.libelle, required this.surAppui, this.icone});

  final String libelle;
  final VoidCallback? surAppui;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: surAppui,
        style: OutlinedButton.styleFrom(
          foregroundColor: CouleursCnx.texte,
          side: const BorderSide(color: CouleursCnx.bordure),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: _ContenuBouton(libelle: libelle, icone: icone),
      ),
    );
  }
}

class _ContenuBouton extends StatelessWidget {
  const _ContenuBouton({required this.libelle, this.icone});

  final String libelle;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    final texte = Text(libelle, maxLines: 1, overflow: TextOverflow.ellipsis);
    if (icone == null) return texte;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 20),
        const SizedBox(width: 8),
        Flexible(child: texte),
      ],
    );
  }
}
