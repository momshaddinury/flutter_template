import 'package:material_ui/material_ui.dart';
import 'package:gap/gap.dart';

import '../../../../domain/entities/profile_entity.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/text/typography.dart';

class ProfileSummary extends StatelessWidget {
  const ProfileSummary({required this.profile, super.key});

  final ProfileEntity profile;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(context.dimensions.space.s16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: context.dimensions.size.iconHero / 2,
              foregroundImage: NetworkImage(profile.imageUrl),
            ),
            Gap(context.dimensions.space.s16),
            HeadingLevel3Text(profile.fullName, textAlign: TextAlign.center),
            Gap(context.dimensions.space.s4),
            BodySmallText.muted(profile.username),
            Gap(context.dimensions.space.s4),
            BodySmallText.muted(profile.email),
          ],
        ),
      ),
    );
  }
}
