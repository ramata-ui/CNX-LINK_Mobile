import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../composants/linky.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'conversation_linky.dart';
import 'modeles_linky.dart';
import 'regles_linky.dart';
import 'texte_linky.dart';

// Ligne du support, la même que celle du pied du menu.
const _telephoneSupport = '+241 76 40 28 86';

// Onglets de la barre du bas : un lien vers eux change d'onglet au lieu d'empiler une page.
const _onglets = {Routes.tableauDeBord, Routes.pipeline, Routes.rendezVous, Routes.documents, Routes.profil};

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
    final uri = Uri.tryParse(adresse);
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _fermer() => context.canPop() ? context.pop() : context.go(Routes.tableauDeBord);

  void _fermerPuisOuvrir(String route) {
    final routeur = GoRouter.of(context);
    _fermer();
    _onglets.contains(route) ? routeur.go(route) : routeur.push(route);
  }

  void _contacter(bool voitSupport) {
    if (voitSupport) {
      _fermerPuisOuvrir(Routes.requetes);
    } else {
      launchUrl(Uri.parse('tel:${_telephoneSupport.replaceAll(' ', '')}'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(conversationLinkyProvider);
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final questions = questionsLinky(widget.chemin, (p) => utilisateur?.peut(p) ?? false);
    final messages = etat.messages;

    // Nouveau message ou attente : la liste (inversée) revient en bas.
    ref.listen(conversationLinkyProvider, (_, _) {
      if (_defilement.hasClients) _defilement.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });

    final elements = <Widget>[
      if (messages.isEmpty) ...[
        const Center(child: ImageLinky(ExpressionLinky.coucou, taille: 96, description: 'Linky vous salue')),
        const SizedBox(height: 8),
      ],
      _Bulle(
        message: MessageLinky(role: RoleMessageLinky.assistant, contenu: messageAccueilLinky, heure: DateTime.now()),
        avecLinky: true,
        surLien: _ouvrirLien,
        sansHeure: true,
      ),
      if (messages.isEmpty && questions.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(left: 44, top: 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final q in questions)
                ActionChip(
                  avatar: Icon(q.icone, size: 18, color: CouleursCnx.primaire),
                  label: Text(q.texte),
                  labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: CouleursCnx.texte),
                  backgroundColor: CouleursCnx.surface,
                  side: const BorderSide(color: CouleursCnx.bordure),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  onPressed: () => _envoyer(q.texte),
                ),
            ],
          ),
        ),
      for (final (index, message) in messages.indexed)
        _Bulle(
          message: message,
          avecLinky: message.deLinky && (index == 0 || !messages[index - 1].deLinky),
          surLien: _ouvrirLien,
          surReessai: message.estErreur && index == messages.length - 1 && !etat.enAttente ? () => _conversation.reessayer(chemin: widget.chemin) : null,
        ),
      if (etat.enAttente)
        const Row(
          children: [
            ImageLinky(ExpressionLinky.ecrit, taille: 36),
            SizedBox(width: 8),
            Text(
              'Linky écrit…',
              style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire, fontStyle: FontStyle.italic),
            ),
          ],
        ),
    ];

    return Scaffold(
      backgroundColor: CouleursCnx.surface,
      body: SafeArea(
        child: Column(
          children: [
            _EnteteLinky(surNouvelle: messages.any((m) => !m.deLinky) ? _conversation.reinitialiser : null, surFermer: _fermer),
            const Divider(height: 1, color: CouleursCnx.bordure),
            Expanded(
              // Inversée : la conversation part du bas et le dernier message reste visible.
              child: ListView(
                controller: _defilement,
                reverse: true,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                children: [for (final element in elements.reversed) Padding(padding: const EdgeInsets.only(bottom: 10), child: element)],
              ),
            ),
            _Saisie(
              controleur: _saisie,
              enAttente: etat.enAttente,
              surEnvoi: _envoyer,
              surContact: () => _contacter(utilisateur?.peut('client.support') ?? false),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnteteLinky extends StatelessWidget {
  const _EnteteLinky({required this.surNouvelle, required this.surFermer});

  final VoidCallback? surNouvelle;
  final VoidCallback surFermer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 10),
      child: Row(
        children: [
          const ImageLinky(ExpressionLinky.clignement, taille: 40),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Linky', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                Text('Assistant CNX LINK', style: TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire)),
              ],
            ),
          ),
          if (surNouvelle != null) IconButton(tooltip: 'Nouvelle conversation', onPressed: surNouvelle, icon: const Icon(Icons.restart_alt_rounded)),
          IconButton(tooltip: 'Fermer', onPressed: surFermer, icon: const Icon(Icons.close_rounded)),
        ],
      ),
    );
  }
}

class _Bulle extends StatelessWidget {
  const _Bulle({required this.message, required this.avecLinky, required this.surLien, this.surReessai, this.sansHeure = false});

  final MessageLinky message;

  // Premier message d'une suite de réponses : Linky s'affiche à côté.
  final bool avecLinky;
  final ValueChanged<String> surLien;
  final VoidCallback? surReessai;
  final bool sansHeure;

  @override
  Widget build(BuildContext context) {
    final heure = sansHeure ? null : FormatCnx.heure(message.heure);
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
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(4),
                  ),
                ),
                child: Text(message.contenu, style: const TextStyle(color: Colors.white, fontSize: 14.5, height: 1.4)),
              ),
              if (heure != null) _Heure(heure),
            ],
          ),
        ),
      );
    }

    final erreur = message.estErreur;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 36, child: avecLinky ? ImageLinky(erreur ? ExpressionLinky.oups : ExpressionLinky.tete, taille: 36) : null),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: erreur ? const Color(0xFFFFF1F0) : const Color(0xFFF3F4F6),
                  border: erreur ? Border.all(color: const Color(0xFFF5C2BE)) : null,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: erreur
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.error_outline_rounded, size: 18, color: CouleursCnx.erreur),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(message.contenu, style: const TextStyle(fontSize: 14, color: CouleursCnx.erreur)),
                          ),
                        ],
                      )
                    : TexteLinky(
                        message.contenu,
                        surLien: surLien,
                        style: const TextStyle(fontSize: 14.5, height: 1.45, color: CouleursCnx.texte),
                      ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (heure != null) _Heure(heure),
                  if (!erreur && !sansHeure) _Copier(message.contenu),
                  if (surReessai != null)
                    TextButton.icon(
                      onPressed: surReessai,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Réessayer'),
                      style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire, visualDensity: VisualDensity.compact),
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

class _Saisie extends StatelessWidget {
  const _Saisie({required this.controleur, required this.enAttente, required this.surEnvoi, required this.surContact});

  final TextEditingController controleur;
  final bool enAttente;
  final VoidCallback surEnvoi;
  final VoidCallback surContact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: CouleursCnx.bordure)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: controleur,
                    enabled: !enAttente,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: longueurMaxMessage,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => surEnvoi(),
                    decoration: InputDecoration(
                      hintText: 'Écrivez votre question',
                      counterText: '',
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFFF3F4F6),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder(
                  valueListenable: controleur,
                  builder: (context, valeur, _) {
                    final actif = !enAttente && valeur.text.trim().isNotEmpty;
                    return IconButton.filled(
                      tooltip: 'Envoyer',
                      onPressed: actif ? surEnvoi : null,
                      style: IconButton.styleFrom(
                        backgroundColor: CouleursCnx.primaire,
                        disabledBackgroundColor: const Color(0xFFD1D5DB),
                        fixedSize: const Size(46, 46),
                      ),
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Ne saisissez pas de données personnelles ou confidentielles. ',
                  style: TextStyle(fontSize: 11.5, color: CouleursCnx.texteSecondaire),
                ),
                GestureDetector(
                  onTap: surContact,
                  child: const Text(
                    "Contacter l'équipe CNX",
                    style: TextStyle(fontSize: 11.5, color: CouleursCnx.primaire, fontWeight: FontWeight.w600, decoration: TextDecoration.underline),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
