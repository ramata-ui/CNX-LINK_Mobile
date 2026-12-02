import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/session/utilisateur.dart';
import '../../../noyau/theme/couleurs.dart';
import '../modeles_profil.dart';
import '../photo/changer_photo_profil.dart';

// Photo ronde bordée de blanc avec l'appareil photo (caméra ou galerie), nom,
// poste et organisation, puis le statut du compte.
class IdentiteProfil extends ConsumerWidget {
  const IdentiteProfil({super.key, required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = utilisateur;
    final fonction = ValeursProfil.de(u).fonction.trim();
    final role = u.libelleRole.trim();
    final sousTitre = [
      if (fonction.isNotEmpty) fonction else if (role.isNotEmpty) role,
      if (u.organisation.isNotEmpty) u.organisation,
    ].join(' · ');
    void changerPhoto() => changerPhotoProfil(context, ref, u);

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            GestureDetector(
              onTap: changerPhoto,
              child: _Photo(utilisateur: u),
            ),
            Positioned(
              right: -2,
              bottom: 2,
              child: Tooltip(
                message: 'Changer la photo',
                child: Material(
                  color: CouleursCnx.primaire,
                  shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 3)),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: changerPhoto,
                    child: const SizedBox.square(
                      dimension: 36,
                      child: Icon(Icons.photo_camera_rounded, size: 17, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          u.nomComplet,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        if (sousTitre.isNotEmpty)
          Text(
            sousTitre,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
          ),
        Text(
          u.email,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: Color(0xFF8D97A5)),
        ),
        const SizedBox(height: 8),
        _PastilleStatut(actif: u.estActif),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context) {
    final initiales = Center(
      child: Text(
        FormatCnx.initiales(utilisateur.nomComplet),
        style: const TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w600,
          color: CouleursCnx.texteAvatar,
        ),
      ),
    );
    return Container(
      width: 104,
      height: 104,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: CouleursCnx.fondAvatar,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 4),
      ),
      child: utilisateur.photoUrl == null
          ? initiales
          : Image.network(
              utilisateur.photoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => initiales,
            ),
    );
  }
}

class _PastilleStatut extends StatelessWidget {
  const _PastilleStatut({required this.actif});

  final bool actif;

  @override
  Widget build(BuildContext context) {
    final couleur = actif ? const Color(0xFF0F5B36) : CouleursCnx.texteSecondaire;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: actif ? const Color(0xFF8FD6B0) : const Color(0xFFD5D9E0)),
      ),
      child: Text(
        actif ? 'Compte actif' : 'Compte inactif',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: couleur),
      ),
    );
  }
}
