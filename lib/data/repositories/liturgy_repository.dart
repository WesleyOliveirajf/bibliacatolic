import '../models/liturgy_models.dart';

/// Contrato de acesso aos dados da tela Hoje (celebração, leituras e reflexão).
///
/// Na Etapa 1 utiliza fonte local de demonstração; na Etapa 3 pode receber uma
/// implementação apoiada pelo Supabase sem alterar os widgets.
abstract interface class LiturgyRepository {
  /// Retorna os dados litúrgicos para [date], ou `null` quando não houver
  /// conteúdo disponível para a data solicitada (nunca substitui silenciosamente
  /// por uma data antiga).
  Future<LiturgicalDay?> fetchDay(DateTime date);
}
