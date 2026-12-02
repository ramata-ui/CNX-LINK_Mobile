import 'package:flutter/material.dart';

import '../../../composants/linky.dart';
import '../../../noyau/theme/couleurs.dart';
import '../regles_linky.dart';

// Conversation vide (maquette « 23 · Linky ») : Linky fait coucou à côté de
// « Bonjour Prénom ! », puis les questions proposées pour l'écran d'où l'on
// vient, en grandes lignes arrondies ; une ligne envoie sa question.
class AccueilLinky extends StatelessWidget {
  const AccueilLinky({
    super.key,
    required this.prenom,
    required this.questions,
    required this.surQuestion,
  });

  final String? prenom;
  final List<QuestionLinky> questions;
  final ValueChanged<String> surQuestion;

  @override
  Widget build(BuildContext context) {
    final salut = prenom == null || prenom!.trim().isEmpty ? 'Bonjour !' : 'Bonjour $prenom !';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        Row(
          children: [
            const ImageLinky(ExpressionLinky.coucou, taille: 86, description: 'Linky vous salue'),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    salut,
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.1),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Posez-moi une question sur la navigation dans CNX LINK.',
                    style: TextStyle(fontSize: 14, color: CouleursCnx.texteSecondaire),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (questions.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(6, 22, 6, 10),
            child: Text(
              'Questions sur cet écran',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: CouleursCnx.texteSecondaire,
              ),
            ),
          ),
          for (final question in questions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _LigneQuestion(
                question: question,
                surAppui: () => surQuestion(question.texte),
              ),
            ),
        ],
      ],
    );
  }
}

class _LigneQuestion extends StatelessWidget {
  const _LigneQuestion({required this.question, required this.surAppui});

  final QuestionLinky question;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.85),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFE7ECEA)),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        onTap: surAppui,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: CouleursCnx.primaireClair,
                  shape: BoxShape.circle,
                ),
                child: Icon(question.icone, size: 20, color: CouleursCnx.primaire),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  question.texte,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
