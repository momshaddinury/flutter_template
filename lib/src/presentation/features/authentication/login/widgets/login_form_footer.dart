part of '../view/login_page.dart';

class _FormFooter extends StatelessWidget {
  const _FormFooter({required this.shouldRemember});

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
