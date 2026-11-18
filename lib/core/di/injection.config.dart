// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    as _i163;
import 'package:get_it/get_it.dart' as _i174;
import 'package:google_sign_in/google_sign_in.dart' as _i116;
import 'package:injectable/injectable.dart' as _i526;
import 'package:supabase_flutter/supabase_flutter.dart' as _i454;
import 'package:thoothu/core/di/app_module.dart' as _i1051;
import 'package:thoothu/core/services/letter_events.dart' as _i854;
import 'package:thoothu/features/auth/data/datasources/auth_remote_data_source.dart'
    as _i541;
import 'package:thoothu/features/auth/data/repositories/auth_repository_impl.dart'
    as _i764;
import 'package:thoothu/features/auth/domain/repositories/auth_repository.dart'
    as _i220;
import 'package:thoothu/features/auth/domain/usecases/auth_usecases.dart'
    as _i717;
import 'package:thoothu/features/auth/presentation/cubit/delete_account_cubit.dart'
    as _i253;
import 'package:thoothu/features/auth/presentation/cubit/forgot_password_cubit.dart'
    as _i92;
import 'package:thoothu/features/auth/presentation/cubit/login_cubit.dart'
    as _i1024;
import 'package:thoothu/features/auth/presentation/cubit/logout_cubit.dart'
    as _i152;
import 'package:thoothu/features/auth/presentation/cubit/register_cubit.dart'
    as _i657;
import 'package:thoothu/features/auth/presentation/cubit/reset_password_cubit.dart'
    as _i473;
import 'package:thoothu/features/auth/presentation/cubit/session_cubit.dart'
    as _i438;
import 'package:thoothu/features/auth/presentation/cubit/verify_email_cubit.dart'
    as _i314;
import 'package:thoothu/features/home/data/datasources/home_remote_data_source.dart'
    as _i967;
import 'package:thoothu/features/home/data/repositories/home_repository_impl.dart'
    as _i212;
import 'package:thoothu/features/home/domain/repositories/home_repository.dart'
    as _i95;
import 'package:thoothu/features/home/domain/usecases/get_home_summary.dart'
    as _i329;
import 'package:thoothu/features/home/presentation/cubit/home_cubit.dart'
    as _i752;
import 'package:thoothu/features/letters/data/datasources/letters_remote_data_source.dart'
    as _i532;
import 'package:thoothu/features/letters/data/repositories/letters_repository_impl.dart'
    as _i102;
import 'package:thoothu/features/letters/domain/repositories/letters_repository.dart'
    as _i120;
import 'package:thoothu/features/letters/domain/usecases/letter_usecases.dart'
    as _i941;
import 'package:thoothu/features/letters/presentation/cubit/compose_letter_cubit.dart'
    as _i640;
import 'package:thoothu/features/letters/presentation/cubit/inbox_cubit.dart'
    as _i215;
import 'package:thoothu/features/letters/presentation/cubit/letter_detail_cubit.dart'
    as _i470;
import 'package:thoothu/features/letters/presentation/cubit/letter_list_cubit.dart'
    as _i955;
import 'package:thoothu/features/letters/presentation/cubit/preview_letter_cubit.dart'
    as _i682;
import 'package:thoothu/features/letters/presentation/cubit/reply_cubit.dart'
    as _i792;
import 'package:thoothu/features/notifications/data/datasources/device_token_remote_data_source.dart'
    as _i284;
import 'package:thoothu/features/notifications/data/datasources/notification_remote_data_source.dart'
    as _i555;
import 'package:thoothu/features/notifications/data/repositories/notification_repository_impl.dart'
    as _i950;
import 'package:thoothu/features/notifications/data/services/push_notification_service.dart'
    as _i466;
import 'package:thoothu/features/notifications/domain/repositories/notification_repository.dart'
    as _i472;
import 'package:thoothu/features/notifications/domain/services/push_notification_gateway.dart'
    as _i276;
import 'package:thoothu/features/notifications/domain/usecases/notification_usecases.dart'
    as _i47;
import 'package:thoothu/features/notifications/presentation/cubit/letter_notification_cubit.dart'
    as _i917;
import 'package:thoothu/features/notifications/presentation/cubit/notification_cubit.dart'
    as _i426;
import 'package:thoothu/features/profile/data/datasources/profile_remote_data_source.dart'
    as _i483;
import 'package:thoothu/features/profile/data/repositories/profile_repository_impl.dart'
    as _i633;
import 'package:thoothu/features/profile/domain/repositories/profile_repository.dart'
    as _i614;
import 'package:thoothu/features/profile/domain/usecases/profile_usecases.dart'
    as _i210;
import 'package:thoothu/features/profile/presentation/cubit/edit_profile_cubit.dart'
    as _i323;
import 'package:thoothu/features/profile/presentation/cubit/profile_setup_cubit.dart'
    as _i869;
import 'package:thoothu/features/profile/presentation/cubit/profile_stats_cubit.dart'
    as _i699;
import 'package:thoothu/features/profile/presentation/cubit/public_profile_cubit.dart'
    as _i58;
import 'package:thoothu/features/profile/presentation/cubit/user_search_cubit.dart'
    as _i36;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final appModule = _$AppModule();
    gh.lazySingleton<_i454.SupabaseClient>(() => appModule.supabaseClient);
    gh.lazySingleton<_i116.GoogleSignIn>(() => appModule.googleSignIn);
    gh.lazySingleton<_i163.FlutterLocalNotificationsPlugin>(
      () => appModule.localNotifications,
    );
    gh.lazySingleton<_i854.LetterEvents>(() => _i854.LetterEvents());
    gh.factory<_i541.AuthRemoteDataSource>(
      () => _i541.AuthRemoteDataSource(
        gh<_i454.SupabaseClient>(),
        gh<_i116.GoogleSignIn>(),
      ),
    );
    gh.factory<_i967.HomeRemoteDataSource>(
      () => _i967.HomeRemoteDataSource(gh<_i454.SupabaseClient>()),
    );
    gh.factory<_i532.LettersRemoteDataSource>(
      () => _i532.LettersRemoteDataSource(gh<_i454.SupabaseClient>()),
    );
    gh.factory<_i284.DeviceTokenRemoteDataSource>(
      () => _i284.DeviceTokenRemoteDataSource(gh<_i454.SupabaseClient>()),
    );
    gh.factory<_i555.NotificationRemoteDataSource>(
      () => _i555.NotificationRemoteDataSource(gh<_i454.SupabaseClient>()),
    );
    gh.factory<_i483.ProfileRemoteDataSource>(
      () => _i483.ProfileRemoteDataSource(gh<_i454.SupabaseClient>()),
    );
    gh.lazySingleton<_i472.NotificationRepository>(
      () => _i950.NotificationRepositoryImpl(
        gh<_i284.DeviceTokenRemoteDataSource>(),
        gh<_i555.NotificationRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i95.HomeRepository>(
      () => _i212.HomeRepositoryImpl(gh<_i967.HomeRemoteDataSource>()),
    );
    gh.lazySingleton<_i220.AuthRepository>(
      () => _i764.AuthRepositoryImpl(gh<_i541.AuthRemoteDataSource>()),
    );
    gh.factory<_i640.ComposeLetterCubit>(
      () => _i640.ComposeLetterCubit(
        saveDraft: gh<_i941.SaveLetterDraft>(),
        sendDraft: gh<_i941.SendLetterDraft>(),
        uploadAttachment: gh<_i941.UploadLetterAttachment>(),
        removeAttachment: gh<_i941.RemoveLetterAttachment>(),
        deleteDraft: gh<_i941.DeleteLetterDraft>(),
        getLetter: gh<_i941.GetLetter>(),
      ),
    );
    gh.lazySingleton<_i120.LettersRepository>(
      () => _i102.LettersRepositoryImpl(
        gh<_i532.LettersRemoteDataSource>(),
        gh<_i854.LetterEvents>(),
      ),
    );
    gh.lazySingleton<_i614.ProfileRepository>(
      () => _i633.ProfileRepositoryImpl(gh<_i483.ProfileRemoteDataSource>()),
    );
    gh.factory<_i210.GetMyProfile>(
      () => _i210.GetMyProfile(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.GetProfileById>(
      () => _i210.GetProfileById(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.CreateProfile>(
      () => _i210.CreateProfile(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.UpdateProfile>(
      () => _i210.UpdateProfile(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.SearchUsers>(
      () => _i210.SearchUsers(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.IsUsernameAvailable>(
      () => _i210.IsUsernameAvailable(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.UploadAvatar>(
      () => _i210.UploadAvatar(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.GetMyPartner>(
      () => _i210.GetMyPartner(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.CreateInviteCode>(
      () => _i210.CreateInviteCode(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.RedeemInviteCode>(
      () => _i210.RedeemInviteCode(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.UnlinkPartner>(
      () => _i210.UnlinkPartner(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.GetInviteCreatorProfile>(
      () => _i210.GetInviteCreatorProfile(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.SendPartnerRequest>(
      () => _i210.SendPartnerRequest(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.GetPendingPartnerRequests>(
      () => _i210.GetPendingPartnerRequests(gh<_i614.ProfileRepository>()),
    );
    gh.factory<_i210.RespondPartnerRequest>(
      () => _i210.RespondPartnerRequest(gh<_i614.ProfileRepository>()),
    );
    gh.lazySingleton<_i276.PushNotificationGateway>(
      () => _i466.PushNotificationService(
        gh<_i163.FlutterLocalNotificationsPlugin>(),
        gh<_i854.LetterEvents>(),
      ),
    );
    gh.factory<_i36.UserSearchCubit>(
      () => _i36.UserSearchCubit(gh<_i210.SearchUsers>()),
    );
    gh.factory<_i869.ProfileSetupCubit>(
      () => _i869.ProfileSetupCubit(
        gh<_i210.IsUsernameAvailable>(),
        gh<_i210.UploadAvatar>(),
        gh<_i210.CreateProfile>(),
      ),
    );
    gh.factory<_i329.GetHomeSummary>(
      () => _i329.GetHomeSummary(gh<_i95.HomeRepository>()),
    );
    gh.factory<_i47.RegisterDeviceToken>(
      () => _i47.RegisterDeviceToken(gh<_i472.NotificationRepository>()),
    );
    gh.factory<_i47.RemoveDeviceToken>(
      () => _i47.RemoveDeviceToken(gh<_i472.NotificationRepository>()),
    );
    gh.factory<_i47.GetLetterNotifications>(
      () => _i47.GetLetterNotifications(gh<_i472.NotificationRepository>()),
    );
    gh.factory<_i47.GetNotificationUnreadCount>(
      () => _i47.GetNotificationUnreadCount(gh<_i472.NotificationRepository>()),
    );
    gh.factory<_i47.MarkNotificationRead>(
      () => _i47.MarkNotificationRead(gh<_i472.NotificationRepository>()),
    );
    gh.factory<_i47.MarkAllNotificationsRead>(
      () => _i47.MarkAllNotificationsRead(gh<_i472.NotificationRepository>()),
    );
    gh.factory<_i47.GetNotificationPreferences>(
      () => _i47.GetNotificationPreferences(gh<_i472.NotificationRepository>()),
    );
    gh.factory<_i47.UpdateNotificationPreferences>(
      () => _i47.UpdateNotificationPreferences(
        gh<_i472.NotificationRepository>(),
      ),
    );
    gh.factory<_i752.HomeCubit>(
      () =>
          _i752.HomeCubit(gh<_i329.GetHomeSummary>(), gh<_i854.LetterEvents>()),
    );
    gh.factory<_i717.SignIn>(() => _i717.SignIn(gh<_i220.AuthRepository>()));
    gh.factory<_i717.SignUp>(() => _i717.SignUp(gh<_i220.AuthRepository>()));
    gh.factory<_i717.SignInWithGoogle>(
      () => _i717.SignInWithGoogle(gh<_i220.AuthRepository>()),
    );
    gh.factory<_i717.SignOut>(() => _i717.SignOut(gh<_i220.AuthRepository>()));
    gh.factory<_i717.SendPasswordReset>(
      () => _i717.SendPasswordReset(gh<_i220.AuthRepository>()),
    );
    gh.factory<_i717.UpdatePassword>(
      () => _i717.UpdatePassword(gh<_i220.AuthRepository>()),
    );
    gh.factory<_i717.VerifySignUpOtp>(
      () => _i717.VerifySignUpOtp(gh<_i220.AuthRepository>()),
    );
    gh.factory<_i717.ResendSignUpOtp>(
      () => _i717.ResendSignUpOtp(gh<_i220.AuthRepository>()),
    );
    gh.factory<_i717.DeleteAccount>(
      () => _i717.DeleteAccount(gh<_i220.AuthRepository>()),
    );
    gh.factory<_i717.WatchAuthChanges>(
      () => _i717.WatchAuthChanges(gh<_i220.AuthRepository>()),
    );
    gh.factory<_i323.EditProfileCubit>(
      () => _i323.EditProfileCubit(
        gh<_i210.IsUsernameAvailable>(),
        gh<_i210.UploadAvatar>(),
        gh<_i210.UpdateProfile>(),
      ),
    );
    gh.factory<_i92.ForgotPasswordCubit>(
      () => _i92.ForgotPasswordCubit(gh<_i717.SendPasswordReset>()),
    );
    gh.lazySingleton<_i438.SessionCubit>(
      () => _i438.SessionCubit(
        gh<_i717.WatchAuthChanges>(),
        gh<_i210.GetMyProfile>(),
      ),
    );
    gh.factory<_i941.SendLetter>(
      () => _i941.SendLetter(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.ReplyToLetter>(
      () => _i941.ReplyToLetter(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.GetInbox>(
      () => _i941.GetInbox(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.GetSentLetters>(
      () => _i941.GetSentLetters(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.GetLetter>(
      () => _i941.GetLetter(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.GetLetterThread>(
      () => _i941.GetLetterThread(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.MarkLetterRead>(
      () => _i941.MarkLetterRead(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.GetLetterStats>(
      () => _i941.GetLetterStats(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.GetUnreadCount>(
      () => _i941.GetUnreadCount(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.GetDrafts>(
      () => _i941.GetDrafts(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.GetArchivedLetters>(
      () => _i941.GetArchivedLetters(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.SaveLetterDraft>(
      () => _i941.SaveLetterDraft(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.SendLetterDraft>(
      () => _i941.SendLetterDraft(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.DeleteLetterDraft>(
      () => _i941.DeleteLetterDraft(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.OpenLetter>(
      () => _i941.OpenLetter(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.ArchiveLetter>(
      () => _i941.ArchiveLetter(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.UploadLetterAttachment>(
      () => _i941.UploadLetterAttachment(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i941.RemoveLetterAttachment>(
      () => _i941.RemoveLetterAttachment(gh<_i120.LettersRepository>()),
    );
    gh.factory<_i58.PublicProfileCubit>(
      () => _i58.PublicProfileCubit(gh<_i210.GetProfileById>()),
    );
    gh.lazySingleton<_i426.NotificationCubit>(
      () => _i426.NotificationCubit(
        gh<_i276.PushNotificationGateway>(),
        gh<_i47.RegisterDeviceToken>(),
        gh<_i47.RemoveDeviceToken>(),
      ),
    );
    gh.factory<_i917.LetterNotificationCubit>(
      () => _i917.LetterNotificationCubit(
        gh<_i47.GetLetterNotifications>(),
        gh<_i47.GetNotificationUnreadCount>(),
        gh<_i47.MarkNotificationRead>(),
        gh<_i47.MarkAllNotificationsRead>(),
        gh<_i47.GetNotificationPreferences>(),
        gh<_i47.UpdateNotificationPreferences>(),
      ),
    );
    gh.factory<_i955.LetterListCubit>(
      () => _i955.LetterListCubit(
        gh<_i941.GetInbox>(),
        gh<_i941.GetSentLetters>(),
        gh<_i941.GetDrafts>(),
        gh<_i941.GetArchivedLetters>(),
        gh<_i941.GetUnreadCount>(),
        gh<_i941.ArchiveLetter>(),
        gh<_i941.DeleteLetterDraft>(),
        gh<_i854.LetterEvents>(),
      ),
    );
    gh.factory<_i657.RegisterCubit>(
      () =>
          _i657.RegisterCubit(gh<_i717.SignUp>(), gh<_i717.SignInWithGoogle>()),
    );
    gh.factory<_i215.SentLettersCubit>(
      () => _i215.SentLettersCubit(
        gh<_i941.GetSentLetters>(),
        gh<_i854.LetterEvents>(),
      ),
    );
    gh.factory<_i1024.LoginCubit>(
      () => _i1024.LoginCubit(gh<_i717.SignIn>(), gh<_i717.SignInWithGoogle>()),
    );
    gh.factory<_i314.VerifyEmailCubit>(
      () => _i314.VerifyEmailCubit(
        gh<_i717.VerifySignUpOtp>(),
        gh<_i717.ResendSignUpOtp>(),
      ),
    );
    gh.factory<_i215.InboxCubit>(
      () => _i215.InboxCubit(gh<_i941.GetInbox>(), gh<_i854.LetterEvents>()),
    );
    gh.factory<_i473.ResetPasswordCubit>(
      () => _i473.ResetPasswordCubit(gh<_i717.UpdatePassword>()),
    );
    gh.factory<_i152.LogoutCubit>(
      () =>
          _i152.LogoutCubit(gh<_i717.SignOut>(), gh<_i426.NotificationCubit>()),
    );
    gh.factory<_i470.LetterDetailCubit>(
      () => _i470.LetterDetailCubit(
        gh<_i941.GetLetterThread>(),
        gh<_i941.OpenLetter>(),
        gh<_i941.ArchiveLetter>(),
      ),
    );
    gh.factory<_i792.ReplyCubit>(
      () => _i792.ReplyCubit(gh<_i941.ReplyToLetter>()),
    );
    gh.factory<_i699.ProfileStatsCubit>(
      () => _i699.ProfileStatsCubit(
        gh<_i941.GetLetterStats>(),
        gh<_i854.LetterEvents>(),
      ),
    );
    gh.factory<_i682.PreviewLetterCubit>(
      () => _i682.PreviewLetterCubit(
        gh<_i941.SendLetter>(),
        sendDraft: gh<_i941.SendLetterDraft>(),
      ),
    );
    gh.factory<_i253.DeleteAccountCubit>(
      () => _i253.DeleteAccountCubit(
        gh<_i717.DeleteAccount>(),
        gh<_i426.NotificationCubit>(),
      ),
    );
    return this;
  }
}

class _$AppModule extends _i1051.AppModule {}
