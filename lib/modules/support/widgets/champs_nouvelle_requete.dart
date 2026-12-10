import 'package:flutter/material.dart';

import '../../../noyau/fichiers/classement_document.dart';
import '../../../noyau/theme/couleurs.dart';
import '../modeles_support.dart';
import '../regles_support.dart';
import 'feuille_choix.dart';

// Champs de la nouvelle requête (maquette « 17b ») : listes douces qui
// s'ouvrent en feuille, priorités en pilules, pièce jointe en pointillés.

const _fondDoux = Color(0xFFF7F9FA);
const _bordDoux = Color(0xFFE8ECEF);
const _gris = Color(0xFF9AA3AF);
const _vert = Color(0xFF1D7852);

class LibelleChamp extends StatelessWidget {
  const LibelleChamp(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 6),
    child: Text(
      texte,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: CouleursCnx.texteCorps,
      ),
    ),
  );
}

// Liste douce : champ gris clair à chevron ; le toucher ouvre la feuille de choix.
class ListeDouce<T> extends StatelessWidget {
  const ListeDouce({
    super.key,
    required this.libelle,
    required this.indication,
    required this.valeur,
    required this.options,
    required this.surChoix,
    this.titreFeuille,
    this.sousTitreFeuille,
    this.erreur,
  });

  final String libelle;
  final String indication;
  final T? valeur;
  final List<({T valeur, String libelle})> options;

  // null : liste verrouillée ou indisponible.
  final ValueChanged<T>? surChoix;
  final String? titreFeuille;
  final String? sousTitreFeuille;
  final String? erreur;

  Future<void> _ouvrir(BuildContext context) async {
    final choix = await choisirDansFeuille<T>(
      context,
      titre: titreFeuille ?? libelle,
      sousTitre: sousTitreFeuille,
      options: options,
      valeur: valeur,
    );
    if (choix != null) surChoix?.call(choix);
  }

  @override
  Widget build(BuildContext context) {
    final choisi = options.where((o) => o.valeur == valeur).firstOrNull?.libelle;
    final actif = surChoix != null && options.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LibelleChamp(libelle),
        Semantics(
          button: true,
          enabled: actif,
          label: '$libelle : ${choisi ?? indication}',
          excludeSemantics: true,
          child: Material(
            color: _fondDoux,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: erreur == null ? _bordDoux : CouleursCnx.erreur),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: actif ? () => _ouvrir(context) : null,
              child: Container(
                constraints: const BoxConstraints(minHeight: 50),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        choisi ?? indication,
                        style: TextStyle(
                          fontSize: 15,
                          color: choisi == null ? _gris : CouleursCnx.texte,
                        ),
                      ),
                    ),
                    Icon(
                      actif ? Icons.keyboard_arrow_down_rounded : Icons.lock_outline_rounded,
                      size: actif ? 20 : 16,
                      color: _gris,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (erreur != null) _Erreur(erreur!),
      ],
    );
  }
}

// Priorités du serveur en pilules, chacune à sa couleur ; la choisie est pleine.
class PrioritesEnPilules extends StatelessWidget {
  const PrioritesEnPilules({
    super.key,
    required this.priorites,
    required this.valeur,
    required this.surChoix,
    this.erreur,
  });

  final List<PrioriteRequete> priorites;
  final String? valeur;
  final ValueChanged<String>? surChoix;
  final String? erreur;

  @override
  Widget build(BuildContext context) {
    final pilules = [
      for (final p in priorites)
        _Pilule(
          libelle: p.libelle,
          couleur: couleursPriorite(p.libelle).$2,
          choisie: p.code == valeur,
          surAppui: surChoix == null ? null : () => surChoix!(p.code),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LibelleChamp('Priorité'),
        // Jusqu'à quatre sur une ligne, à parts égales ; au-delà, elles passent à la ligne.
        priorites.length <= 4
            ? Row(
                children: [
                  for (final (index, pilule) in pilules.indexed) ...[
                    if (index > 0) const SizedBox(width: 6),
                    Expanded(child: pilule),
                  ],
                ],
              )
            : Wrap(spacing: 6, runSpacing: 6, children: pilules),
        if (erreur != null) _Erreur(erreur!),
      ],
    );
  }
}

class _Pilule extends StatelessWidget {
  const _Pilule({
    required this.libelle,
    required this.couleur,
    required this.choisie,
    required this.surAppui,
  });

  final String libelle;
  final Color couleur;
  final bool choisie;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: choisie,
      button: true,
      child: Material(
        color: choisie ? couleur : _fondDoux,
        shape: StadiumBorder(side: BorderSide(color: choisie ? couleur : _bordDoux)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: surAppui,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                libelle,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: choisie ? Colors.white : couleur,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Pièce jointe : zone en pointillés verts, puis le fichier choisi en pastille.
class ZonePieceJointe extends StatelessWidget {
  const ZonePieceJointe({
    super.key,
    required this.fichier,
    required this.surChoix,
    required this.surRetrait,
  });

  final FichierClasse? fichier;
  final VoidCallback? surChoix;
  final VoidCallback? surRetrait;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LibelleChamp('Pièce jointe'),
        if (fichier == null)
          CustomPaint(
            painter: const _Pointilles(),
            child: Material(
              color: const Color(0xFFF7FBF9),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: surChoix,
                child: const SizedBox(
                  height: 50,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.attach_file_rounded, size: 18, color: _vert),
                      SizedBox(width: 8),
                      Text(
                        'Joindre un fichier',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: _vert),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else
          Align(
            alignment: Alignment.centerLeft,
            child: InputChip(
              backgroundColor: const Color(0xFFF7FBF9),
              side: const BorderSide(color: Color(0xFFB7C9BF)),
              avatar: const Icon(Icons.insert_drive_file_outlined, size: 18, color: _vert),
              label: Text(fichier!.libelle, overflow: TextOverflow.ellipsis),
              onDeleted: surRetrait,
            ),
          ),
      ],
    );
  }
}

// Bordure arrondie en pointillés.
class _Pointilles extends CustomPainter {
  const _Pointilles();

  @override
  void paint(Canvas canvas, Size size) {
    final pinceau = Paint()
      ..color = const Color(0xFFB7C9BF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final contour = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)).deflate(0.75),
      );
    for (final morceau in contour.computeMetrics()) {
      for (var debut = 0.0; debut < morceau.length; debut += 10) {
        canvas.drawPath(morceau.extractPath(debut, debut + 6), pinceau);
      }
    }
  }

  @override
  bool shouldRepaint(_Pointilles ancien) => false;
}

// Remarque à la place d'un champ (aucun projet en cours, par exemple).
class RemarqueChamp extends StatelessWidget {
  const RemarqueChamp({super.key, required this.libelle, required this.texte});

  final String libelle;
  final String texte;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LibelleChamp(libelle),
      Text(texte, style: const TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire)),
    ],
  );
}

class _Erreur extends StatelessWidget {
  const _Erreur(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, top: 6),
    child: Text(texte, style: const TextStyle(fontSize: 12, color: CouleursCnx.erreur)),
  );
}
