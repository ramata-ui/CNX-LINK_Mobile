import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/linky.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/ouverture_liens.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'conversation_linky.dart';
import 'modeles_linky.dart';
import 'regles_linky.dart';
import 'texte_linky.dart';
import 'widgets/accueil_linky.dart';
import 'widgets/entete_linky.dart';
import 'widgets/saisie_linky.dart';

// Onglets de la barre du bas : un lien vers eux change d'onglet au lieu d'empiler une page.
const _onglets = {
  Routes.tableauDeBord,
  Routes.pipeline,
  Routes.rendezVous,
  Routes.documents,
  Routes.profil,
};

// Chat Linky en plein écran, ouvert depuis la bulle flottante. `chemin` : l'écran
// d'où il est ouvert, envoyé avec chaque question pour une réponse adaptée.
class EcranLinky extends ConsumerStatefulWidget {
  const EcranLinky({super.key, required this.chemin});

  final String chemin;

  @override
  ConsumerState<EcranLinky> createState() => _EcranLinkyState();
}

class _EcranLinkyState extends ConsumerState<EcranLinky> {
  final _saisie = TextEditingController();
  final _defilement = ScrollController();

  @override
  void dispose() {
    _saisie.dispose();
    _defilement.dispose();
    super.dispose();
  }

  ConversationLinky get _conversation => ref.read(conversationLinkyProvider.notifier);

  void _envoyer([String? texte]) {
    final contenu = (texte ?? _saisie.text).trim();
    if (contenu.isEmpty || ref.read(conversationLinkyProvider).enAttente) return;
    if (texte == null) _saisie.clear();
    _conversation.envoyer(contenu, chemin: widget.chemin);
  }

  // Lien d'une réponse : un écran de CNX LINK s'ouvre dans l'application
  // (la conversation reste gardée), le reste dans l'application du téléphone.
  Future<void> _ouvrirLien(String adresse) async {
    final route = routeAppDe(adresse);
    if (route != null) {
      _fermerPuisOuvrir(route);
      return;
    }
    await ouvrirPageWeb(adresse);
  }

  void _fermer() => context.canPop() ? context.pop() : context.go(Routes.tableauDeBord);

  void _fermerPuisOuvrir(String route) {
    final routeur = GoRouter.of(context);
    _fermer();
    _onglets.contains(route) ? routeur.go(route) : routeur.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(conversationLinkyProvider);
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final questions = questionsLinky(widget.chemin, (p) => utilisateur?.peut(p) ?? false);
    final messages = etat.messages;

    // Nouveau message ou attente : la liste (inversée) revient en bas.
    ref.listen(conversationLinkyProvider, (_, _) {
      if (_defilement.hasClients) {
        _defilement.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });

    final elements = <Widget>[
      for (final (index, message) in messages.indexed)
        _Bulle(
          message: message,
          avecLinky: message.deLinky && (index == 0 || !messages[index - 1].deLinky),
          surLien: _ouvrirLien,
          surReessai: message.estErreur && index == messages.length - 1 && !etat.enAttente
              ? () => _conversation.reessayer(chemin: widget.chemin)
              : null,
        ),
      if (etat.enAttente)
        Row(
          children: [
            const SizedBox(width: 44),
            Container(
              padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ImageLinky(ExpressionLinky.ecrit, taille: 34),
                  SizedBox(width: 6),
                  Text(
                    'Linky écrit…',
                    style: TextStyle(
                      fontSize: 13,
                      color: CouleursCnx.texteSecondaire,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: _fondLinky),
        child: SafeArea(
          child: Column(
            children: [
              EnteteLinky(
                enConversation: messages.isNotEmpty,
                surNouvelle: messages.any((m) => !m.deLinky) ? _conversation.reinitialiser : null,
                surFermer: _fermer,
                surTerminer: () {
                  _conversation.reinitialiser();
                  _fermer();
                },
              ),
              Expanded(
                child: messages.isEmpty
                    ? AccueilLinky(
                        prenom: utilisateur?.prenom,
                        questions: questions,
                        surQuestion: _envoyer,
                      )
                    // Inversée : la conversation part du bas et le dernier message reste visible.
                    : ListView(
                        controller: _defilement,
                        reverse: true,
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                        children: [
                          for (final element in elements.reversed)
                            Padding(padding: const EdgeInsets.only(bottom: 12), child: element),
                        ],
                      ),
              ),
              SaisieLinky(controleur: _saisie, enAttente: etat.enAttente, surEnvoi: _envoyer),
            ],
          ),
        ),
      ),
    );
  }
}

// Fond très clair aux taches vertes douces, comme la maquette.
const _fondLinky = RadialGradient(
  center: Alignment(0.85, -0.95),
  radius: 1.2,
  colors: [Color(0xFFCDEBDB), Color(0xFFF7FAF8)],
  stops: [0, 0.55],
);

class _Bulle extends StatelessWidget {
  const _Bulle({
    required this.message,
    required this.avecLinky,
    required this.surLien,
    this.surReessai,
  });

  final MessageLinky message;

  // Premier message d'une suite de réponses : Linky s'affiche à côté.
  final bool avecLinky;
  final ValueChanged<String> surLien;
  final VoidCallback? surReessai;

  @override
  Widget build(BuildContext context) {
    final heure = FormatCnx.heure(message.heure);
    if (!message.deLinky) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  color: CouleursCnx.primaire,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(4),
                  ),
                ),
                child: Text(
                  message.contenu,
                  style: const TextStyle(color: Colors.white, fontSize: 14.5, height: 1.4),
                ),
              ),
              _Heure(heure),
            ],
          ),
        ),
      );
    }

    final erreur = message.estErreur;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 36,
          child: avecLinky
              ? ImageLinky(erreur ? ExpressionLinky.oups : ExpressionLinky.tete, taille: 36)
              : null,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: erreur ? const Color(0xFFFFF1F0) : Colors.white,
                  border: erreur ? Border.all(color: const Color(0xFFF5C2BE)) : null,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                child: erreur
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: CouleursCnx.erreur,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              message.contenu,
                              style: const TextStyle(fontSize: 14, color: CouleursCnx.erreur),
                            ),
                          ),
                        ],
                      )
                    : TexteLinky(
                        message.contenu,
                        surLien: surLien,
                        style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.45,
                          color: CouleursCnx.texte,
                        ),
                      ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Heure(heure),
                  if (!erreur) _Copier(message.contenu),
                  if (surReessai != null)
                    TextButton.icon(
                      onPressed: surReessai,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Réessayer'),
                      style: TextButton.styleFrom(
                        foregroundColor: CouleursCnx.primaire,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Heure extends StatelessWidget {
  const _Heure(this.heure);

  final String heure;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 3, left: 2, right: 2),
    child: Text(heure, style: const TextStyle(fontSize: 11, color: CouleursCnx.texteSecondaire)),
  );
}

// Copie une réponse de Linky.
class _Copier extends StatefulWidget {
  const _Copier(this.texte);

  final String texte;

  @override
  State<_Copier> createState() => _CopierState();
}

class _CopierState extends State<_Copier> {
  bool _copie = false;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: _copie ? 'Copié' : 'Copier la réponse',
      visualDensity: VisualDensity.compact,
      iconSize: 16,
      color: _copie ? CouleursCnx.primaire : CouleursCnx.texteSecondaire,
      icon: Icon(_copie ? Icons.check_rounded : Icons.copy_rounded),
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: widget.texte));
        if (!mounted) return;
        setState(() => _copie = true);
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        if (mounted) setState(() => _copie = false);
      },
    );
  }
}
