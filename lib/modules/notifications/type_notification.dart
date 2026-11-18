import 'package:flutter/material.dart';

import 'modeles_notifications.dart';

// Type affiché au-dessus du texte d'une notification (« Projet », « Tâche »…),
// déduit comme le titre sur le site web : identifiants présents, puis nom de la classe.
enum TypeNotification {
  message('Message', Icons.chat_bubble_outline_rounded),
  requete('Requête', Icons.support_agent_rounded),
  acces("Demande d'accès", Icons.how_to_reg_outlined),
  annonce('Annonce', Icons.campaign_outlined),
  tache('Tâche', Icons.check_box_outlined),
  rendezVous('Rendez-vous', Icons.event_outlined),
  projet('Projet', Icons.layers_outlined),
  document('Document', Icons.description_outlined),
  commentaire('Commentaire', Icons.mode_comment_outlined),
  autre('Notification', Icons.notifications_none_rounded);

  const TypeNotification(this.libelle, this.icone);

  final String libelle;
  final IconData icone;
}

TypeNotification typeNotification(NotificationRecue notification) {
  final classe = notification.classe;
  final d = notification.donnees;
  bool contient(String motif) => RegExp(motif, caseSensitive: false).hasMatch(classe);
  final acces = d['access_request_id'] != null || contient('AccessRequest');

  if (classe == 'NewMessageNotification' || d['discussion_id'] != null) {
    return TypeNotification.message;
  }
  if (d['appointment_id'] != null || contient('Appointment')) return TypeNotification.rendezVous;
  if (acces) return TypeNotification.acces;
  if (d['request_id'] != null || d['ticket_number'] != null || contient('Request')) {
    return TypeNotification.requete;
  }
  if (contient('Comment')) return TypeNotification.commentaire;
  if (d['event_id'] != null || contient('Event|Announcement')) return TypeNotification.annonce;
  if (contient('Task')) return TypeNotification.tache;
  if (d['project_id'] != null || contient('Project|Offer|Opportunit')) {
    return TypeNotification.projet;
  }
  if (d['document_id'] != null || contient('Document')) return TypeNotification.document;
  if (contient('Message')) return TypeNotification.message;
  return TypeNotification.autre;
}
