import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../noyau/theme/couleurs.dart';
import 'barre_commandes_visio.dart';
import 'petite_fenetre_visio.dart';
import 'reactions_visio.dart';
import 'vignette_visio.dart';

// Mise en page de l'appel, comme un appel vidéo de messagerie : vidéo en plein
// écran (ou mosaïque, ou écran partagé), en-tête avec titre et durée, ronds
// translucides à droite, petite fenêtre déplaçable, réactions, barre en bas.
class SceneVisio extends StatelessWidget {
  const SceneVisio({
    super.key,
    required this.enReunion,
    required this.connexionEnCours,
    required this.erreur,
    required this.local,
    required this.distants,
    required this.nomParticipant,
    required this.titre,
    required this.sousTitre,
    required this.avertissement,
    required this.enregistre,
    required this.bandeauFin,
    required this.reactions,
    required this.selecteurReactions,
    required this.surRetour,
    required this.surErreurRetour,
    required this.boutonsHaut,
    required this.barre,
  });

  final bool enReunion;
  final bool connexionEnCours;
  final String? erreur;
  final LocalParticipant? local;
  final List<RemoteParticipant> distants;
  final String Function(Participant participant) nomParticipant;
  final String titre;
  final String sousTitre;
  final String? avertissement;
  final bool enregistre;
  final Widget? bandeauFin;
  final List<ReactionVisio> reactions;
  final Widget? selecteurReactions;
  final VoidCallback surRetour;
  final VoidCallback surErreurRetour;
  final List<Widget> boutonsHaut;
  final Widget barre;

  // Premier écran partagé par un participant, affiché en grand.
  ({VideoTrack piste, String nom})? get _ecranPartage {
    for (final p in distants) {
      final piste = p.videoTrackPublications
          .where((t) => t.source == TrackSource.screenShareVideo && t.track != null && !t.muted)
          .firstOrNull
          ?.track;
      if (piste != null) return (piste: piste, nom: nomParticipant(p));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final marges = MediaQuery.paddingOf(context);
    final ecran = _ecranPartage;
    final moi = local;
    final petiteFenetre = enReunion && moi != null && (distants.length == 1 || ecran != null);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (!enReunion)
          _Etat(connexionEnCours: connexionEnCours, erreur: erreur, surRetour: surErreurRetour)
        else if (ecran != null)
          VignetteEcranVisio(piste: ecran.piste, libelle: 'Écran de ${ecran.nom}')
        else
          _Videos(local: moi, distants: distants),
        // Dégradés pour lire le titre et la barre sur la vidéo.
        const _Degrade(enHaut: true),
        const _Degrade(enHaut: false),
        if (petiteFenetre)
          PetiteFenetreVisio(
            participant: moi,
            margeHaut: marges.top + 140,
            margeBas: marges.bottom + 112,
          ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _EnTete(
                  titre: titre,
                  sousTitre: sousTitre,
                  enregistre: enregistre,
                  surRetour: surRetour,
                  action: enReunion && boutonsHaut.isNotEmpty ? boutonsHaut.first : null,
                ),
                if (avertissement != null) _Avertissement(texte: avertissement!),
                ?bandeauFin,
              ],
            ),
          ),
        ),
        if (enReunion && boutonsHaut.length > 1)
          Positioned(
            right: 16,
            top: marges.top + 74 + (bandeauFin == null ? 0 : 96),
            child: Column(spacing: 12, children: boutonsHaut.skip(1).toList()),
          ),
        if (enReunion)
          Positioned(
            left: 16,
            bottom: marges.bottom + 104,
            child: BullesReactions(reactions: reactions),
          ),
        if (enReunion && selecteurReactions != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: marges.bottom + 102,
            child: Center(child: selecteurReactions),
          ),
        if (enReunion) Positioned(left: 16, right: 16, bottom: marges.bottom + 16, child: barre),
      ],
    );
  }
}

// Seul : sa caméra en plein écran. À deux : l'autre en plein écran (la petite
// fenêtre est posée par-dessus). À plusieurs : mosaïque de deux colonnes.
class _Videos extends StatelessWidget {
  const _Videos({required this.local, required this.distants});

  final LocalParticipant? local;
  final List<RemoteParticipant> distants;

  @override
  Widget build(BuildContext context) {
    final moi = local;
    if (distants.isEmpty) {
      return moi == null ? const SizedBox.shrink() : VignetteVisio(participant: moi, estMoi: true);
    }
    if (distants.length == 1) return VignetteVisio(participant: distants.first, estMoi: false);
    final tous = <Participant>[?moi, ...distants];
    final marges = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(6, marges.top + 70, 6, marges.bottom + 96),
      child: LayoutBuilder(
        builder: (context, contraintes) {
          final lignes = (tous.length / 2).ceil();
          final hauteur = (contraintes.maxHeight - 6 * (lignes - 1)) / lignes;
          return GridView.builder(
            padding: EdgeInsets.zero,
            physics: lignes > 3 ? null : const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: ((contraintes.maxWidth - 6) / 2) / hauteur.clamp(140, 1000),
            ),
            itemCount: tous.length,
            itemBuilder: (_, i) => VignetteVisio(
              participant: tous[i],
              estMoi: tous[i] == moi,
              rayon: 14,
              avecNom: true,
            ),
          );
        },
      ),
    );
  }
}

// Connexion en cours, ou erreur avec le retour au rendez-vous.
class _Etat extends StatelessWidget {
  const _Etat({required this.connexionEnCours, required this.erreur, required this.surRetour});

  final bool connexionEnCours;
  final String? erreur;
  final VoidCallback surRetour;

  @override
  Widget build(BuildContext context) {
    if (connexionEnCours) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 14),
            Text('Connexion à la réunion…', style: TextStyle(color: Colors.white70)),
          ],
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.videocam_off_rounded, color: Colors.white54, size: 48),
            const SizedBox(height: 12),
            Text(
              erreur ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: surRetour,
              style: FilledButton.styleFrom(backgroundColor: CouleursCnx.primaire),
              child: const Text('Retour au rendez-vous'),
            ),
          ],
        ),
      ),
    );
  }
}

// Rond retour à gauche, titre et durée centrés en blanc (avec le badge
// « Enregistrement »), action à droite.
class _EnTete extends StatelessWidget {
  const _EnTete({
    required this.titre,
    required this.sousTitre,
    required this.enregistre,
    required this.surRetour,
    this.action,
  });

  final String titre;
  final String sousTitre;
  final bool enregistre;
  final VoidCallback surRetour;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          BoutonFlottantVisio(
            icone: Icons.arrow_back_ios_new_rounded,
            libelle: 'Quitter la réunion',
            surAppui: surRetour,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  titre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(sousTitre, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                if (enregistre) const _BadgeEnregistrement(),
              ],
            ),
          ),
          // Même largeur que le rond retour pour garder le titre centré.
          action ?? const SizedBox(width: 50),
        ],
      ),
    );
  }
}

class _BadgeEnregistrement extends StatelessWidget {
  const _BadgeEnregistrement();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0x55B53434),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: Color(0xFFE5484D)),
          SizedBox(width: 6),
          Text(
            'Enregistrement',
            style: TextStyle(color: Color(0xFFF4A3A3), fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _Avertissement extends StatelessWidget {
  const _Avertissement({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
      child: Text(texte, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
    );
  }
}

class _Degrade extends StatelessWidget {
  const _Degrade({required this.enHaut});

  final bool enHaut;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: enHaut ? 0 : null,
      bottom: enHaut ? null : 0,
      height: 160,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: enHaut ? Alignment.topCenter : Alignment.bottomCenter,
              end: enHaut ? Alignment.bottomCenter : Alignment.topCenter,
              colors: const [Color(0x99000000), Color(0x00000000)],
            ),
          ),
        ),
      ),
    );
  }
}
