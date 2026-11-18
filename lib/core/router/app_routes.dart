/// Every named location used by the app.
///
/// Keeping paths in one place prevents typos between pages, the router and
/// notification deep links.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';

  static const login = '/login';
  static const signIn = '/sign-in';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const verifyEmail = '/verify-email';
  static const setupProfile = '/setup-profile';
  static const completeProfile = '/complete-profile';
  static const authCallback = '/auth-callback';

  static const home = '/home';
  static const letters = '/letters';
  static const inbox = '/inbox';
  static const sent = '/sent';
  static const notifications = '/notifications';
  static const memories = '/memories';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const connectPartner = '/connect-partner';
  static const inviteCode = '/invite-code';
  static const partnerRequests = '/partner-requests';

  static const write = '/write';
  static const writePreview = '/write/preview';
  static const privacyPolicy = '/privacy-policy';
  static const termsAndConditions = '/terms-and-conditions';
  static const search = '/search';

  static String letter(String id) => '/letters/$id';

  static String sentLetter(String id) => '/letters/$id/sent';

  static String reply(String id) => '/letters/$id/reply';

  static String user(String id) => '/users/$id';

  static String lettersTab(String tab) => '$letters?tab=$tab';

  /// Routes that can be shown without a session.
  static const guestOnly = {
    onboarding,
    login,
    signIn,
    register,
    forgotPassword,
    resetPassword,
    verifyEmail,
    authCallback,
    splash,
    privacyPolicy,
    termsAndConditions,
  };

  static bool isGuestRoute(String location) {
    return guestOnly.any(
      (path) => location == path || location.startsWith('$path?'),
    );
  }
}
