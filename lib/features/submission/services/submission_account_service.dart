import 'package:material_ui/material_ui.dart';

import '../../account/account_access_page.dart';
import '../../account/account_controller.dart';

enum SubmissionSessionStatus {
  verified,
  busy,
  unavailable,
  notVerified,
  cancelled,
}

class SubmissionAccountService {
  const SubmissionAccountService._();

  static bool isVerified(AccountController? controller) =>
      controller == null ||
      (controller.hasVerifiedSession &&
          controller.profile != null &&
          controller.authStatus == AuthStatus.authenticated);

  static Future<SubmissionSessionStatus> ensureVerified({
    required BuildContext context,
    required AccountController? controller,
  }) async {
    if (controller == null) return SubmissionSessionStatus.verified;

    if (controller.busy) return SubmissionSessionStatus.busy;
    if (controller.authStatus == AuthStatus.unavailable) {
      return SubmissionSessionStatus.unavailable;
    }

    if (controller.authStatus == AuthStatus.initial ||
        controller.authStatus == AuthStatus.restoring) {
      await controller.retrySession();
      if (!context.mounted) return SubmissionSessionStatus.cancelled;
    }

    if (isVerified(controller)) return SubmissionSessionStatus.verified;

    if (controller.authStatus == AuthStatus.guest ||
        controller.authStatus == AuthStatus.expired ||
        !controller.hasVerifiedSession ||
        controller.profile == null) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => AccountAccessPage(
            controller: controller,
            mode: AccountAccess.login,
          ),
        ),
      );
      if (!context.mounted) return SubmissionSessionStatus.cancelled;
    }

    if (isVerified(controller)) return SubmissionSessionStatus.verified;
    return SubmissionSessionStatus.notVerified;
  }

  static Future<bool> retrySession({
    required BuildContext context,
    required AccountController? controller,
  }) async {
    if (controller == null || controller.busy) return false;
    await controller.retrySession();
    return context.mounted && isVerified(controller);
  }
}
