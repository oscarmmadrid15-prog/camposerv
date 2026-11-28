// Solo valores PÚBLICOS. La llave "publishable" de Supabase está pensada para ir en la app;
// la seguridad real la aplican las políticas RLS. No se incluye ninguna llave de servicio.
// Se pueden sobrescribir al compilar: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://akcconkvkyqvowakwcdu.supabase.co',
);
const supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'sb_publishable_RmDUmvoN-KRYiviNeox_GQ_qfzFzgyx',
);
