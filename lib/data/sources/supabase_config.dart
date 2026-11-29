/// Endereço e chave **publicável** do projeto Supabase.
///
/// A chave publicável pode ficar no site: o acesso é limitado pelas políticas
/// RLS do banco. Nunca coloque aqui a chave `service_role` ou outra secreta.
/// Para apontar a outro projeto, use
/// `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`.
abstract final class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ufuciobyiyohsstelexc.supabase.co',
  );

  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_hf-zQrddHRB4HgVh-eAnrA_V6zOSS8A',
  );
}
