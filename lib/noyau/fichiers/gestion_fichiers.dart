import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../api/exceptions_reseau.dart';
import '../api/resultat.dart';
import '../fournisseurs_noyau.dart';

// Téléchargement et ouverture des fichiers de l'API, et choix de fichiers à envoyer.
// Partagé par le pipeline, le support et les documents.
class GestionFichiers {
  const GestionFichiers(this._dio);

  final Dio _dio;

  // Essaie chaque adresse dans l'ordre (route de téléchargement de l'API, puis
  // fichier du stockage), enregistre le premier contenu obtenu dans le dossier
  // temporaire et l'ouvre avec l'application du téléphone qui sait le lire.
  Future<Resultat<void>> ouvrir({required List<String> adresses, required String nom}) async {
    ExceptionCnx derniere = const IntrouvableException('Fichier introuvable sur le serveur.');
    for (final adresse in adresses) {
      try {
        final reponse = await _dio.get<List<int>>(
          adresse,
          options: Options(responseType: ResponseType.bytes),
        );
        final dossier = Directory('${(await getTemporaryDirectory()).path}/cnx_link');
        await dossier.create(recursive: true);
        final fichier = File('${dossier.path}/${_nomSur(nom)}');
        await fichier.writeAsBytes(reponse.data ?? const []);
        final ouverture = await OpenFilex.open(fichier.path);
        if (ouverture.type == ResultType.noAppToOpen) {
          return const Echec(
            ServeurException('Aucune application du téléphone ne sait ouvrir ce type de fichier.'),
          );
        }
        return const Succes(null);
      } on DioException catch (erreur) {
        derniere = convertirErreurDio(erreur);
        // Accès refusé : inutile d'essayer les autres adresses.
        if (derniere is AccesRefuseException) break;
      } on FileSystemException {
        return const Echec(
          ServeurException("Impossible d'enregistrer le fichier sur le téléphone."),
        );
      }
    }
    return Echec(derniere);
  }

  // Ouvre le sélecteur de fichiers du téléphone ; liste vide si l'utilisateur annule.
  Future<List<File>> choisir() async {
    final choisis = await FilePicker.pickFiles();
    return [
      for (final fichier in choisis)
        if (fichier.path != null) File(fichier.path!),
    ];
  }

  // Retire les caractères interdits dans un nom de fichier.
  static String _nomSur(String nom) {
    final propre = nom.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    return propre.isEmpty ? 'document' : propre;
  }
}

final gestionFichiersProvider = Provider<GestionFichiers>(
  (ref) => GestionFichiers(ref.read(dioProvider)),
);

// Fichier local prêt à être envoyé en multipart.
Future<MultipartFile> versEnvoi(File fichier) =>
    MultipartFile.fromFile(fichier.path, filename: fichier.uri.pathSegments.last);
