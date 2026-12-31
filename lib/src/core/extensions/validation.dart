import 'package:material_ui/material_ui.dart';

import '../utiliity/validation/validation.dart';

extension ValidatorContextExtension on BuildContext {
  Validator get validator => Validator(this);
}
