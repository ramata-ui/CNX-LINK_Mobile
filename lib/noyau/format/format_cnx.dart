import 'package:intl/intl.dart';

// Affichage des dates et nombres au format français.
// initializeDateFormatting('fr_FR') est appelé dans main().
abstract final class FormatCnx {
  static final _nombre = NumberFormat.decimalPattern('fr_FR');
  static final _dateLongue = DateFormat('d MMMM yyyy', 'fr_FR');
  static final _jourMois = DateFormat('d MMM', 'fr_FR');
  static final _jourComplet = DateFormat('EEEE d MMMM yyyy', 'fr_FR');
  static final _jourSemaine = DateFormat('EEE', 'fr_FR');

  // 12 450
  static String nombre(num valeur) => _nombre.format(valeur);

  // 03/11/2026
  static String date(DateTime? valeur) {
    if (valeur == null) return '—';
    return '${_deuxChiffres(valeur.day)}/${_deuxChiffres(valeur.month)}/${valeur.year}';
  }

  // 3 novembre 2026
  static String dateLongue(DateTime valeur) => _dateLongue.format(valeur);

  // 3 nov.
  static String jourMois(DateTime valeur) => _jourMois.format(valeur);

  // mardi 4 novembre 2026
  static String jourComplet(DateTime valeur) => _jourComplet.format(valeur);

  // mar.
  static String jourSemaine(DateTime valeur) => _jourSemaine.format(valeur);

  // « Samedi 31 octobre ».
  static String jourSansAnnee(DateTime valeur) =>
      _majuscule(DateFormat('EEEE d MMMM', 'fr_FR').format(valeur));

  // « Octobre 2026 ».
  static String moisAnnee(DateTime valeur) =>
      _majuscule(DateFormat('MMMM yyyy', 'fr_FR').format(valeur));

  static String _majuscule(String texte) =>
      texte.isEmpty ? texte : texte[0].toUpperCase() + texte.substring(1);

  // 14:05
  static String heure(DateTime valeur) =>
      '${_deuxChiffres(valeur.hour)}:${_deuxChiffres(valeur.minute)}';

  // « à l'instant », « il y a 5 min », « il y a 2 h », « hier », puis la date.
  static String depuis(DateTime valeur, {DateTime? maintenant}) {
    final ecart = (maintenant ?? DateTime.now()).difference(valeur);
    if (ecart.inMinutes < 1) return "à l'instant";
    if (ecart.inHours < 1) return 'il y a ${ecart.inMinutes} min';
    if (ecart.inDays < 1) return 'il y a ${ecart.inHours} h';
    if (ecart.inDays == 1) return 'hier';
    if (ecart.inDays < 7) return 'il y a ${ecart.inDays} jours';
    return date(valeur);
  }

  // Initiales d'un nom pour les avatars : « Awa Diallo » donne « AD ».
  static String initiales(String nomComplet) {
    final mots = nomComplet.trim().split(RegExp(r'\s+')).where((mot) => mot.isNotEmpty);
    return mots.take(2).map((mot) => mot[0].toUpperCase()).join();
  }

  static String _deuxChiffres(int n) => n.toString().padLeft(2, '0');
}
