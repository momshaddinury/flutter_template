import 'package:flutter/material.dart';

import '../../../../core/extensions/localization.dart';
import '../../../core/theme/theme.dart';

/// One page of the onboarding carousel.
typedef OnboardingItem = ({
  int index,
  String title,
  Widget image,
  List<String> features,
});

List<OnboardingItem> onboardingItems(BuildContext context) => [
  (
    index: 0,
    title: context.locale.learnFlutterTitle,
    image: FlutterLogo(size: context.dimensions.layout.logo),
    features: [
      context.locale.learnFlutterSubtitle,
      context.locale.learnFlutterDescription,
    ],
  ),
  (
    index: 1,
    title: context.locale.joinCommunityTitle,
    image: FlutterLogo(size: context.dimensions.layout.logo),
    features: [
      context.locale.joinCommunitySubtitle,
      context.locale.joinCommunityDescription,
    ],
  ),
  (
    index: 2,
    title: context.locale.buildDeployTitle,
    image: FlutterLogo(size: context.dimensions.layout.logo),
    features: [
      context.locale.buildDeploySubtitle,
      context.locale.buildDeployDescription,
    ],
  ),
];
