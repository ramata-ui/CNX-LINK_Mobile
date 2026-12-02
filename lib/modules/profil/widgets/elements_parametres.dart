import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Briques de l'écran Notifications & sécurité (maquette « 29 ») : titre de
// section, carte blanche arrondie aux lignes séparées, ligne avec son icône
// dans un rond gris, son titre, sa précision et, à droite, un interrupteur ou une flèche.

class TitreSectionParametres extends StatelessWidget {
  const TitreSectionParametres(this.titre, {super.key});

  final String titre;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
    child: Text(titre, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
  );
}

class CarteParametres extends StatelessWidget {
  const CarteParametres({super.key, required this.lignes});

  final List<Widget> lignes;

  @override
  Widget build(BuildContext context) => Material(
    color: CouleursCnx.surface,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (final (index, ligne) in lignes.indexed) ...[
            if (index > 0)
              const Divider(height: 1, indent: 14, endIndent: 14, color: Color(0xFFEEF0F3)),
            ligne,
          ],
        ],
      ),
    ),
  );
}

class LigneParametre extends StatelessWidget {
  const LigneParametre({
    super.key,
    required this.icone,
    required this.titre,
    this.precision,
    this.droite,
    this.surAppui,
    this.dessous,
  });

  final IconData icone;
  final String titre;
  final Widget? precision;
  final Widget? droite;
  final VoidCallback? surAppui;

  // Action secondaire sous la ligne (ex. « Envoyer une notification de test »).
  final Widget? dessous;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: surAppui,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(color: Color(0xFFF4F6F5), shape: BoxShape.circle),
                  child: Icon(icone, size: 19, color: CouleursCnx.primaire),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titre,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      if (precision != null)
                        DefaultTextStyle.merge(
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: CouleursCnx.texteSecondaire,
                          ),
                          child: precision!,
                        ),
                    ],
                  ),
                ),
                if (droite != null) ...[const SizedBox(width: 8), droite!],
              ],
            ),
            if (dessous != null) Padding(padding: const EdgeInsets.only(left: 50), child: dessous),
          ],
        ),
      ),
    );
  }
}

// Flèche à droite d'une ligne qui ouvre une feuille.
class FlecheParametre extends StatelessWidget {
  const FlecheParametre({super.key});

  @override
  Widget build(BuildContext context) =>
      const Icon(Icons.arrow_forward_rounded, size: 20, color: CouleursCnx.texte);
}

// Interrupteur vert ; pendant un envoi, un petit cercle de chargement à sa place.
class InterrupteurParametre extends StatelessWidget {
  const InterrupteurParametre({
    super.key,
    required this.valeur,
    required this.surChangement,
    this.enCours = false,
  });

  final bool valeur;
  final ValueChanged<bool>? surChangement;
  final bool enCours;

  @override
  Widget build(BuildContext context) {
    if (enCours) {
      return const SizedBox(
        width: 52,
        child: Center(
          child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
    }
    return Switch(value: valeur, activeTrackColor: CouleursCnx.primaire, onChanged: surChangement);
  }
}
