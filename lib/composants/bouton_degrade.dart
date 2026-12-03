import 'package:flutter/material.dart';

// Grand bouton en pilule au dégradé vert (maquettes « Mes informations » et
// « Nouvelle requête ») : gris quand il est désactivé, rond de chargement
// pendant l'envoi.
class BoutonDegrade extends StatelessWidget {
  const BoutonDegrade({
    super.key,
    required this.libelle,
    required this.surAppui,
    this.icone,
    this.enCours = false,
  });

  final String libelle;
  final VoidCallback? surAppui;
  final IconData? icone;
  final bool enCours;

  @override
  Widget build(BuildContext context) {
    final actif = surAppui != null || enCours;
    return Material(
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        height: 54,
        decoration: BoxDecoration(
          gradient: actif
              ? const LinearGradient(colors: [Color(0xFF3FA372), Color(0xFF1D7852)])
              : null,
          color: actif ? null : const Color(0xFFD5D9E0),
        ),
        child: InkWell(
          onTap: enCours ? null : surAppui,
          child: Center(
            child: enCours
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icone != null) ...[
                        Icon(icone, size: 19, color: Colors.white),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        libelle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
