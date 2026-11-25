import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../noyau/navigation/routes.dart';
import '../regles_documentation.dart';
import 'carte_module.dart';

// Une catégorie du centre d'aide : son intitulé en capitales, puis ses modules.
class SectionCategorie extends StatelessWidget {
  const SectionCategorie({super.key, required this.categorie});

  final CategorieDocumentation categorie;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 26),
        Text(
          categorie.categorie.toUpperCase(),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: Color(0xFF9AA3AF),
          ),
        ),
        for (final module in categorie.modules) ...[
          const SizedBox(height: 12),
          CarteModule(
            module: module,
            surAppui: () => context.push(Routes.versModuleDocumentation(module.id)),
          ),
        ],
      ],
    );
  }
}
