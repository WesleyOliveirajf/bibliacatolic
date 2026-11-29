/// Estado padronizado para telas assíncronas (seção 18.1 do SDD).
///
/// Separa explicitamente carregamento, conteúdo disponível, sem conteúdo e
/// erro recuperável.
sealed class ContentState<T> {
  const ContentState();
}

final class ContentLoading<T> extends ContentState<T> {
  const ContentLoading();
}

final class ContentData<T> extends ContentState<T> {
  const ContentData(this.data);

  final T data;
}

final class ContentEmpty<T> extends ContentState<T> {
  const ContentEmpty({required this.title, required this.message});

  final String title;
  final String message;
}

final class ContentError<T> extends ContentState<T> {
  const ContentError({required this.title, required this.message});

  final String title;
  final String message;
}
