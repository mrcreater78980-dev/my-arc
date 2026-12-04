import '../config.dart';
import 'auth_service.dart';
import 'local_auth_service.dart';
import 'supabase_auth_service.dart';

/// `lib/config.dart`-д Supabase тохируулсан бол үүлэн, үгүй бол төхөөрөмжийн горим.
Future<AuthService> createAuthService() async {
  if (AppConfig.cloudEnabled) {
    return SupabaseAuthService.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  }
  return LocalAuthService.create();
}
