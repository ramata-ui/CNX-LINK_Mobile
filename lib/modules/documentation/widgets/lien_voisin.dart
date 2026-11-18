import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../contenu_documentation.dart';

// Module voisin, en bas de page : remplace la page courante.
class LienVoisin extends StatelessWidget {
  const LienVoisin({
    super.key,
    required this.sens,
    required this.module,
    required this.versLaDroite,
  });

  final String sens;
  final ModuleDocumentation module;
  final bool versLaDroite;

  @override
  Widget build(BuildContext context) {
    final alignement = versLaDroite ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Material(
      color: CouleursCnx.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE8EAED)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushReplacement(Routes.versModuleDocumentation(module.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: alignement,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!versLaDroite)
                    const Icon(
                      Icons.arrow_back_rounded,
                      size: 14,
                      color: CouleursCnx.texteSecondaire,
                    ),
                  Text(
                    ' $sens ',
                    style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
                  ),
                  if (versLaDroite)
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: CouleursCnx.texteSecondaire,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                module.libelle,
                textAlign: versLaDroite ? TextAlign.end : TextAlign.start,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: CouleursCnx.primaire,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
