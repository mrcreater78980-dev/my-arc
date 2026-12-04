/// Бүртгэл, нэвтрэлтийн тохиргоо (Supabase).
///
/// 1. https://supabase.com дээр үнэгүй төсөл үүсгэнэ.
/// 2. Project Settings → API Keys хэсгээс **Project URL** болон
///    **Publishable key** (`sb_publishable_...`, эсвэл хуучин `anon` key)-г хуулна.
/// 3. Доорх хоёр `defaultValue`-д тавина.
///
/// Publishable key нь браузерт ил байх зориулалттай тул repo-д хадгалж болно:
/// хэрэглэгч бүрийн өгөгдлийг `supabase/schema.sql` доторх Row Level Security
/// хамгаална. `service_role` / `sb_secret_...` түлхүүрийг ХЭЗЭЭ Ч энд бүү тавь.
///
/// Хоёулаа хоосон бол апп "төхөөрөмж дээрх бүртгэл" горимоор ажиллана:
/// бүртгэл, өгөгдөл тухайн браузер дотроо л хадгалагдана.
class AppConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  static bool get cloudEnabled =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
