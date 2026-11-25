// Visites guidées, même modèle que le site web (fonctionnalites/visite-guidee).

// `accueil` : visite générale, proposée à la première connexion.
// `module` : guide d'un écran, proposé à la première visite de cet écran.
enum NatureVisite { accueil, module }

// Étape d'une visite : une bulle posée sur un élément de l'écran.
class EtapeVisite {
  const EtapeVisite({
    required this.id,
    required this.titre,
    required this.texte,
    this.cible,
    this.privilege,
    this.dansMenu = false,
    this.centrerSiAbsente = false,
  });

  final String id;
  final String titre;
  final String texte;

  // Nom de la cible (widget CibleVisite). Absent : bulle centrée, sans projecteur.
  final String? cible;

  // Droit sans lequel l'étape n'est jamais montrée.
  final String? privilege;

  // Entrée du menu ☰ : le menu reste ouvert pendant l'étape.
  final bool dansMenu;

  // Cible introuvable : bulle au centre au lieu de passer à l'étape suivante.
  final bool centrerSiAbsente;
}

class VisiteGuidee {
  const VisiteGuidee({
    required this.id,
    required this.nature,
    required this.titre,
    required this.resume,
    required this.etapes,
    this.chemin,
    this.privilege,
    this.version = 1,
  });

  final String id;
  final NatureVisite nature;
  final String titre;

  // Une phrase, pour la liste « Visites guidées » et l'invitation.
  final String resume;

  // Écran où se déroule la visite ; absent pour la visite générale.
  final String? chemin;
  final String? privilege;

  // Version majeure : une nouvelle version est proposée de nouveau, une fois.
  final int version;
  final List<EtapeVisite> etapes;
}

// Valeurs du contrat backend (tour status), reprises du site.
enum StatutVisite {
  nonDemarree('not_started'),
  enCours('in_progress'),
  terminee('completed'),
  ignoree('skipped');

  const StatutVisite(this.code);

  final String code;

  static StatutVisite depuisCode(Object? code) =>
      values.firstWhere((s) => s.code == code, orElse: () => nonDemarree);
}

// Progression d'un compte sur une visite.
class EnregistrementVisite {
  const EnregistrementVisite({
    required this.statut,
    required this.etape,
    required this.version,
    required this.misAJourLe,
  });

  final StatutVisite statut;

  // Dernière étape atteinte, pour reprendre une visite interrompue.
  final int etape;
  final int version;
  final DateTime misAJourLe;

  Map<String, Object> versJson() => {
    'status': statut.code,
    'step': etape,
    'version': version,
    'updated_at': misAJourLe.toIso8601String(),
  };

  factory EnregistrementVisite.depuisJson(Map<String, dynamic> json) => EnregistrementVisite(
    statut: StatutVisite.depuisCode(json['status']),
    etape: (json['step'] as num?)?.toInt() ?? 0,
    version: (json['version'] as num?)?.toInt() ?? 1,
    misAJourLe: DateTime.tryParse('${json['updated_at']}') ?? DateTime(1970),
  );
}

typedef ProgressionVisites = Map<String, EnregistrementVisite>;
