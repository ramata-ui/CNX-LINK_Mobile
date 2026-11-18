import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../contenu_documentation.dart';
import 'icone_module.dart';

// Carte d'un module : icône, nom, description et nombre d'articles.
class CarteModule extends StatelessWidget {
  const CarteModule({super.key, required this.module, required this.surAppui});

  final ModuleDocumentation module;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    final nombre = module.articles.length;
    return Material(
      color: CouleursCnx.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE8EAED)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: surAppui,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconeModule(icone: module.icone),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      module.libelle,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: CouleursCnx.texte,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA3AF)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                module.description,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: CouleursCnx.texteSecondaire,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F6F5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$nombre ${nombre > 1 ? 'articles' : 'article'}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF354155),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
