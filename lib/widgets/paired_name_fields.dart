import 'package:flutter/material.dart';

import '../core/localization/app_strings.dart';
import '../core/utils/marathi_translit.dart';

/// Paired English + Marathi text inputs with automatic offline Marathi spelling suggestion.
class PairedNameFields extends StatelessWidget {
  const PairedNameFields({
    super.key,
    required this.englishController,
    required this.marathiController,
    required this.l10n,
    required this.englishLabel,
    required this.marathiLabel,
    this.autoSuggest = true,
  });

  final TextEditingController englishController;
  final TextEditingController marathiController;
  final L10n l10n;
  final String englishLabel;
  final String marathiLabel;
  final bool autoSuggest;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: englishController,
          maxLength: 80,
          decoration: InputDecoration(
            labelText: englishLabel,
            counterText: '',
          ),
          onChanged: (value) {
            if (autoSuggest && marathiController.text.trim().isEmpty) {
              return;
            }
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: marathiController,
          maxLength: 80,
          decoration: InputDecoration(
            labelText: marathiLabel,
            counterText: '',
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              final src = englishController.text.trim();
              if (src.isNotEmpty) {
                marathiController.text = MarathiTranslit.suggest(src);
              }
            },
            icon: const Icon(Icons.translate, size: 16),
            label: Text(
              l10n.t('इंग्रजीवरून मराठी सुचवा', 'Suggest Marathi from English'),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}
