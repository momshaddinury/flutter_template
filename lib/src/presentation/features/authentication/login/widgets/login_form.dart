import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../../../core/extensions/localization.dart';
import '../../../../../core/extensions/validation.dart';
import '../../../../../core/utiliity/validation/validation.dart';
import '../../../../core/theme/theme.dart';
import 'login_form_footer.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({
    required this.usernameController,
    required this.passwordController,
    required this.shouldRemember,
    super.key,
  });

  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final ValueNotifier<bool> shouldRemember;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  bool _isPasswordVisible = false;

  void _togglePasswordVisibility() {
    setState(() => _isPasswordVisible = !_isPasswordVisible);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextFormField(
          controller: widget.usernameController,
          decoration: InputDecoration(hintText: context.locale.username),
          validator: context.validator.apply([RequiredValidation()]),
        ),
        Gap(context.dimensions.space.s16),
        TextFormField(
          controller: widget.passwordController,
          obscureText: !_isPasswordVisible,
          decoration: InputDecoration(
            hintText: context.locale.password,
            suffixIcon: GestureDetector(
              onTap: _togglePasswordVisibility,
              child: Icon(
                _isPasswordVisible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
          validator: context.validator.apply([RequiredValidation()]),
        ),
        LoginFormFooter(shouldRemember: widget.shouldRemember),
      ],
    );
  }
}
