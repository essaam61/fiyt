import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NumberField extends StatelessWidget {
  const NumberField({
    super.key,
    required this.label,
    required this.controller,
    this.onChanged,
    this.large = false,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback? onChanged;
  final bool large;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        style: large ? Theme.of(context).textTheme.headlineSmall : null,
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => onChanged?.call(),
      );
}

double? parseNumber(TextEditingController c) => double.tryParse(c.text.trim());
