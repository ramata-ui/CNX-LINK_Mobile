// Règles de saisie des formulaires d'accès, identiques à celles du site web.

final _motifEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final _motifTelephone = RegExp(r'^\+?[0-9\s\-()]{7,20}$');

String? exigerTexte(String? valeur, String libelle) {
  if (valeur == null || valeur.trim().isEmpty) return '$libelle est obligatoire.';
  return null;
}

String? validerEmail(String? valeur) {
  if (valeur == null || valeur.trim().isEmpty) return "L'adresse e-mail est obligatoire.";
  if (!_motifEmail.hasMatch(valeur.trim())) return "L'adresse e-mail n'est pas valide.";
  return null;
}

String? validerTelephone(String? valeur) {
  if (valeur == null || valeur.trim().isEmpty) return 'Le téléphone est obligatoire.';
  if (!_motifTelephone.hasMatch(valeur.trim())) return "Le numéro de téléphone n'est pas valide.";
  return null;
}

// Texte saisi, ou null si le champ facultatif est vide.
String? texteOuNul(String valeur) => valeur.trim().isEmpty ? null : valeur.trim();
