import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../noyau/navigation/coquille_principale.dart';
import '../cible_visite.dart';
import '../controleur_visites.dart';
import '../modeles_visite.dart';
import 'bulle_etape.dart';
import 'peintre_projecteur.dart';

// Visite à l'écran : voile avec projecteur sur la cible, bulle au-dessus ou
// en dessous. Une cible absente après une courte attente est sautée (le bloc
// n'existe pas pour ce compte), ou la bulle se centre si l'étape le demande.
class SurcoucheVisite extends ConsumerStatefulWidget {
  const SurcoucheVisite({super.key});

  @override
  ConsumerState<SurcoucheVisite> createState() => _SurcoucheVisiteState();
}

class _SurcoucheVisiteState extends ConsumerState<SurcoucheVisite> {
  static const _attenteMax = Duration(milliseconds: 1600);
  static const _pas = Duration(milliseconds: 100);

  Timer? _suivi;
  Rect? _cible;
  bool _prete = false;
  String? _cleEtape;

  @override
  void dispose() {
    _suivi?.cancel();
    _fermerMenu();
    super.dispose();
  }

  void _preparer(EtatVisites etat) {
    final etape = etat.etape;
    final cle = '${etat.active?.id}:${etat.index}';
    if (etape == null || cle == _cleEtape) return;
    _cleEtape = cle;
    _suivi?.cancel();
    setState(() {
      _prete = false;
      _cible = null;
    });
    etape.dansMenu ? _ouvrirMenu() : _fermerMenu();
    _attendreCible(etape, DateTime.now());
  }

  void _ouvrirMenu() {
    final coquille = cleCoquille.currentState;
    if (coquille != null && !coquille.isDrawerOpen) coquille.openDrawer();
  }

  void _fermerMenu() {
    final coquille = cleCoquille.currentState;
    if (coquille != null && coquille.isDrawerOpen) coquille.closeDrawer();
  }

  // Cherche la cible toutes les 100 ms (navigation, ouverture du menu, chargement).
  void _attendreCible(EtapeVisite etape, DateTime debut) {
    final nom = etape.cible;
    if (nom == null) {
      setState(() => _prete = true);
      return;
    }
    _suivi = Timer.periodic(_pas, (minuteur) {
      if (!mounted) return minuteur.cancel();
      final ecran = MediaQuery.sizeOf(context);
      final contexte = RegistreCibles.contexte(nom, ecran);
      if (contexte != null) {
        minuteur.cancel();
        _montrer(nom, contexte);
      } else if (DateTime.now().difference(debut) > _attenteMax) {
        minuteur.cancel();
        _siAbsente(etape);
      }
    });
  }

  Future<void> _montrer(String nom, BuildContext contexte) async {
    await _defilerVerticalement(contexte);
    if (!mounted) return;
    setState(() {
      _cible = RegistreCibles.cadre(nom, MediaQuery.sizeOf(context));
      _prete = true;
    });
    // La cible peut encore bouger (chargement, animation) : on la suit.
    _suivi = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      final cadre = RegistreCibles.cadre(nom, MediaQuery.sizeOf(context));
      if (cadre != null && cadre != _cible) setState(() => _cible = cadre);
    });
  }

  // Amène la cible à l'écran en ne faisant défiler que les listes verticales :
  // les onglets glissent sur le côté et ne doivent pas bouger pendant la visite.
  Future<void> _defilerVerticalement(BuildContext contexte) async {
    final rendu = contexte.findRenderObject();
    if (rendu == null) return;
    final defilements = <Future<void>>[];
    var liste = Scrollable.maybeOf(contexte);
    while (liste != null) {
      if (axisDirectionToAxis(liste.axisDirection) == Axis.vertical) {
        defilements.add(
          liste.position.ensureVisible(
            rendu,
            alignment: 0.3,
            duration: const Duration(milliseconds: 250),
          ),
        );
      }
      liste = Scrollable.maybeOf(liste.context);
    }
    await Future.wait(defilements);
  }

  void _siAbsente(EtapeVisite etape) {
    if (etape.centrerSiAbsente) {
      setState(() => _prete = true);
    } else {
      ref.read(controleurVisitesProvider.notifier).suivant();
    }
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(controleurVisitesProvider);
    final etape = etat.etape;
    if (etape == null) {
      // Visite finie : on arrête le suivi et on referme le menu s'il était ouvert.
      if (_cleEtape != null) {
        _cleEtape = null;
        _suivi?.cancel();
        WidgetsBinding.instance.addPostFrameCallback((_) => _fermerMenu());
      }
      return const SizedBox.shrink();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _preparer(etat);
    });
    final controleur = ref.read(controleurVisitesProvider.notifier);
    final bulle = BulleEtape(
      etape: etape,
      index: etat.index,
      total: etat.etapes.length,
      surSuivant: controleur.suivant,
      surPrecedent: controleur.precedent,
      surIgnorer: controleur.ignorer,
    );

    return Positioned.fill(
      child: Stack(
        children: [
          // Le voile capte les appuis : l'écran ne bouge pas pendant la visite.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: CustomPaint(
              size: Size.infinite,
              painter: PeintreProjecteur(cible: _prete ? _cible : null),
            ),
          ),
          if (_prete) _PlacementBulle(cible: _cible, bulle: bulle),
        ],
      ),
    );
  }
}

// Bulle sous la cible s'il y a la place, sinon au-dessus ; centrée sans cible.
class _PlacementBulle extends StatelessWidget {
  const _PlacementBulle({required this.cible, required this.bulle});

  final Rect? cible;
  final Widget bulle;

  @override
  Widget build(BuildContext context) {
    final ecran = MediaQuery.sizeOf(context);
    final marges = MediaQuery.paddingOf(context);
    final zone = cible;
    if (zone == null) {
      return Center(
        child: Padding(padding: const EdgeInsets.all(20), child: bulle),
      );
    }
    final enDessous = ecran.height - zone.bottom > zone.top;
    return Positioned(
      left: 16,
      right: 16,
      top: enDessous ? zone.bottom + 14 : null,
      bottom: enDessous ? null : ecran.height - zone.top + 14,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: (enDessous ? ecran.height - zone.bottom : zone.top) - marges.vertical - 20,
        ),
        child: SingleChildScrollView(child: bulle),
      ),
    );
  }
}
