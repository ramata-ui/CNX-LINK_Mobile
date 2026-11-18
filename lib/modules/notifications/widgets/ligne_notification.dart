import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_notifications.dart';
import '../type_notification.dart';

// Une notification : avatar rond (photo de l'expéditeur, sinon icône du type),
// titre en gras puis message, heure dessous. Non lue : fond vert pâle et point vert.
class LigneNotification extends StatelessWidget {
  const LigneNotification({
    super.key,
    required this.notification,
    required this.surAppui,
    required this.surLue,
  });

  final NotificationRecue notification;
  final void Function(NotificationRecue, NotificationFormatee) surAppui;
  final ValueChanged<NotificationRecue> surLue;

  @override
  Widget build(BuildContext context) {
    final formatee = formaterNotification(notification);
    final type = typeNotification(notification);
    final lue = notification.estLue;
    final photo = formatee.photo;
    final icone = Icon(type.icone, size: 20, color: CouleursCnx.primaire);

    final ligne = Material(
      color: lue ? CouleursCnx.surface : const Color(0xFFF1F6F3),
      child: InkWell(
        onTap: () => surAppui(notification, formatee),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFF1F2F4))),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: lue ? const Color(0xFFF1F3F5) : CouleursCnx.surface,
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: photo != null
                    ? Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, _, _) => icone)
                    : icone,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: formatee.titre,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: CouleursCnx.texte,
                            ),
                          ),
                          if (formatee.message.isNotEmpty) TextSpan(text: '  ${formatee.message}'),
                        ],
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      [
                        type.libelle,
                        momentNotification(notification.creeLe),
                      ].where((t) => t.isNotEmpty).join(' · '),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8D97A5)),
                    ),
                  ],
                ),
              ),
              if (!lue)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(left: 10, top: 6),
                  decoration: const BoxDecoration(
                    color: CouleursCnx.primaireVif,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (lue) return ligne;
    return Dismissible(
      key: ValueKey('notification-${notification.id}'),
      direction: DismissDirection.startToEnd,
      dismissThresholds: const {DismissDirection.startToEnd: 0.25},
      // La ligne reste à sa place : elle passe seulement en « lue ».
      confirmDismiss: (_) async {
        surLue(notification);
        return false;
      },
      background: Container(
        color: CouleursCnx.primaireVif,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.done_all_rounded, color: Colors.white),
            SizedBox(height: 2),
            Text(
              'Lue',
              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
      child: ligne,
    );
  }
}
