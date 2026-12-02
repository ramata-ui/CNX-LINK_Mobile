import 'package:flutter/foundation.dart';
import 'package:flutter_background/flutter_background.dart';
import 'package:livekit_client/livekit_client.dart';

// Partage d'écran pendant la visio. Sur Android, la capture d'écran n'est
// permise que sous un service au premier plan (notification « Partage d'écran
// en cours ») : on demande d'abord l'autorisation de capture, puis on démarre
// le service, enfin on publie l'écran — l'ordre exigé par Android 14.

bool _serviceActif = false;

bool get _surAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

// Démarre ou arrête le partage ; renvoie un message d'erreur, ou null si c'est fait.
// Un refus dans la fenêtre d'Android n'est pas une erreur à signaler.
Future<String?> basculerPartageEcran(LocalParticipant local, bool partager) async {
  if (!partager) {
    try {
      await local.setScreenShareEnabled(false);
    } catch (_) {
      // Déjà arrêté.
    }
    await arreterServicePartage();
    return null;
  }
  try {
    if (_surAndroid) {
      // Fonction marquée « expérimentale » par LiveKit, mais c'est celle de son exemple officiel.
      // ignore: experimental_member_use
      final autorise = await Hardware.instance.requestCapturePermission();
      if (!autorise) return '';
      final pret = await FlutterBackground.initialize(
        androidConfig: const FlutterBackgroundAndroidConfig(
          notificationTitle: 'Partage d’écran en cours',
          notificationText: 'Votre écran est visible des participants de la visio CNX-LINK.',
          notificationIcon: AndroidResource(name: 'ic_notification'),
          shouldRequestBatteryOptimizationsOff: false,
        ),
      );
      if (!pret || !await FlutterBackground.enableBackgroundExecution()) {
        return "Impossible de partager l'écran sur ce téléphone.";
      }
      _serviceActif = true;
    }
    await local.setScreenShareEnabled(true);
    return null;
  } catch (_) {
    await arreterServicePartage();
    return "Impossible de partager l'écran.";
  }
}

// Arrête le service au premier plan, s'il tourne (fin du partage, sortie de la salle).
Future<void> arreterServicePartage() async {
  if (!_serviceActif) return;
  _serviceActif = false;
  try {
    await FlutterBackground.disableBackgroundExecution();
  } catch (_) {
    // Service déjà arrêté.
  }
}
