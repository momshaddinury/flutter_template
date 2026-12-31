import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/failure_view.dart';
import '../riverpod/profile_provider.dart';
import '../widgets/profile_summary.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(profileProvider)) {
      AsyncData(:final value) => ProfileSummary(profile: value),
      AsyncError(:final error) => FailureView(
        error: error,
        onRetry: () => ref.invalidate(profileProvider),
      ),
      AsyncLoading() => const Center(child: CircularProgressIndicator()),
    };
  }
}
