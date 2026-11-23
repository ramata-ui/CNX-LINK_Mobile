import 'modeles_visite.dart';

// Règles du site (utilitaires/regles.ts) :
// - visite générale jamais vue : proposée à l'arrivée ;
// - interrompue : une proposition de reprise par lancement de l'application ;
// - terminée ou ignorée : plus jamais, sauf nouvelle version majeure ;
// - guide d'un écran : invitation discrète à la première visite de l'écran,
//   seulement une fois la visite générale réglée.

enum NatureAccueil { bienvenue, nouveautes, reprise }

typedef DecisionAccueil = ({NatureAccueil nature, int etape});

DecisionAccueil? deciderAccueil(
  EnregistrementVisite? enregistrement,
  VisiteGuidee visite, {
  required bool repriseDejaProposee,
}) {
  if (enregistrement == null || enregistrement.statut == StatutVisite.nonDemarree) {
    return (nature: NatureAccueil.bienvenue, etape: 0);
  }
  if (enregistrement.version < visite.version) return (nature: NatureAccueil.nouveautes, etape: 0);
  if (enregistrement.statut != StatutVisite.enCours || repriseDejaProposee) return null;
  // Arrêtée dès la première étape : rien à reprendre, on accueille simplement.
  return enregistrement.etape > 0
      ? (nature: NatureAccueil.reprise, etape: enregistrement.etape)
      : (nature: NatureAccueil.bienvenue, etape: 0);
}

// Visite générale terminée ou ignorée, dans sa version actuelle.
bool estReglee(EnregistrementVisite? enregistrement, VisiteGuidee? visite) {
  if (visite == null) return true;
  return enregistrement != null &&
      enregistrement.version >= visite.version &&
      (enregistrement.statut == StatutVisite.terminee ||
          enregistrement.statut == StatutVisite.ignoree);
}

bool doitInviterModule(EnregistrementVisite? enregistrement, VisiteGuidee visite) {
  if (enregistrement == null || enregistrement.statut == StatutVisite.nonDemarree) return true;
  return enregistrement.version < visite.version;
}

// Étapes que ce compte peut voir (avant de vérifier leur présence à l'écran).
List<EtapeVisite> etapesAutorisees(VisiteGuidee visite, bool Function(String) peut) => [
  for (final etape in visite.etapes)
    if (etape.privilege == null || peut(etape.privilege!)) etape,
];

// Visites que ce compte peut suivre (droits du module et au moins une étape).
List<VisiteGuidee> visitesDisponibles(List<VisiteGuidee> visites, bool Function(String) peut) => [
  for (final visite in visites)
    if ((visite.privilege == null || peut(visite.privilege!)) &&
        etapesAutorisees(visite, peut).isNotEmpty)
      visite,
];

VisiteGuidee? visiteDeLEcran(List<VisiteGuidee> visites, String chemin) =>
    visites.where((v) => v.nature == NatureVisite.module && v.chemin == chemin).firstOrNull;

int nombreTerminees(List<VisiteGuidee> visites, ProgressionVisites progression) =>
    visites.where((visite) {
      final enregistrement = progression[visite.id];
      return enregistrement?.statut == StatutVisite.terminee &&
          enregistrement!.version >= visite.version;
    }).length;

// Environ 20 secondes par étape, une minute au moins.
int minutesVisite(int nombreEtapes) => (nombreEtapes / 3).ceil().clamp(1, 60);

// État affiché dans la liste « Visites guidées ».
enum EtatGuide { nouveau, enCours, vu, ignore }

EtatGuide etatGuide(EnregistrementVisite? enregistrement, VisiteGuidee visite) {
  if (enregistrement == null || enregistrement.version < visite.version) return EtatGuide.nouveau;
  return switch (enregistrement.statut) {
    StatutVisite.nonDemarree => EtatGuide.nouveau,
    StatutVisite.enCours => EtatGuide.enCours,
    StatutVisite.terminee => EtatGuide.vu,
    StatutVisite.ignoree => EtatGuide.ignore,
  };
}

const actionGuide = {
  EtatGuide.nouveau: 'Lancer',
  EtatGuide.enCours: 'Reprendre',
  EtatGuide.vu: 'Revoir',
  EtatGuide.ignore: 'Lancer',
};
