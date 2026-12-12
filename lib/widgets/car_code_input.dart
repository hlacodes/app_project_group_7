import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/app_strings.dart';

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}

/// Text field for a car code: "#" prefix, upper case, letters/digits/dash only.
class CarCodeInput extends StatelessWidget {
  const CarCodeInput({
    super.key,
    required this.controller,
    this.onSubmitted,
    this.hint = 'Car code (try DEMO-001)',
  });

  final TextEditingController controller;
  final VoidCallback? onSubmitted;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.go,
      maxLength: 20,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')),
        _UpperCaseFormatter(),
      ],
      onSubmitted: (_) => onSubmitted?.call(),
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        prefixIcon: Padding(
          padding: EdgeInsets.only(left: 14, right: 6),
          child: Center(
            widthFactor: 1,
            child: Text(context.tr('#'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}
