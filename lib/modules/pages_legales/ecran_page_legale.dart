import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:go_router/go_router.dart';

import '../../composants/etats_affichage.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/ouverture_liens.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_pages_legales.dart';

// Page légale publique, comme /legal/{slug} sur le site web : pastille
// « Document légal », titre, date de mise à jour et contenu HTML de l'éditeur.
class EcranPageLegale extends ConsumerWidget {
  const EcranPageLegale({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(pageLegaleProvider(slug));

    return Scaffold(
      backgroundColor: CouleursCnx.surface,
      appBar: AppBar(
        backgroundColor: CouleursCnx.surface,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Retour',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.connexion),
        ),
      ),
      body: AffichageAsynchrone(
        formeChargement: FormeSquelette.texte,
        valeur: page,
        surReessai: () => ref.invalidate(pageLegaleProvider(slug)),
        contenu: (page) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F8F5),
                  border: Border.all(color: const Color(0xFFCBE8D9)),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'DOCUMENT LÉGAL',
                  style: TextStyle(
                    color: CouleursCnx.primaireVif,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              page.titre,
              style: const TextStyle(
                color: CouleursCnx.texte,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (page.miseAJour != null) ...[
              const SizedBox(height: 6),
              Text(
                'Dernière mise à jour le ${FormatCnx.dateLongue(page.miseAJour!)}',
                style: const TextStyle(color: Color(0xFF8D97A5), fontSize: 12.5),
              ),
            ],
            const Divider(height: 36, color: Color(0xFFF2F4F5)),
            if (page.contenu == null || page.contenu!.trim().isEmpty)
              const Text(
                "Cette page n'a pas encore de contenu.",
                style: TextStyle(color: Color(0xFF8D97A5), fontSize: 13.5),
              )
            else
              HtmlWidget(
                page.contenu!,
                textStyle: const TextStyle(
                  color: CouleursCnx.texteCorps,
                  fontSize: 15,
                  height: 1.6,
                ),
                onTapUrl: (lien) async {
                  await ouvrirLien(GoRouter.of(context), lien);
                  return true;
                },
              ),
          ],
        ),
      ),
    );
  }
}
