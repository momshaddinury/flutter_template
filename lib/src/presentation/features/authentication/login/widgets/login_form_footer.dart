import 'package:flutter/material.dart';

import '../../../../../core/extensions/localization.dart';
import '../../../../core/widgets/text/typography.dart';

class LoginFormFooter extends StatelessWidget {
  const LoginFormFooter({required this.shouldRemember, super.key});

  final ValueNotifier<bool> shouldRemember;

  void _toggleRememberMe(bool? value) {
    shouldRemember.value = value ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(-10, 0),
      child: Row(
        children: [
          ValueListenableBuilder(
            valueListenable: shouldRemember,
            builder: (context, value, _) {
              return Checkbox(value: value, onChanged: _toggleRememberMe);
            },
          ),
          LabelText.muted(context.locale.rememberMe),
        ],
      ),
    );
  }
}
