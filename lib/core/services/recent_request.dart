/// Compartilha uma operação em curso e, por um intervalo curto, seu sucesso.
/// A chave deve identificar a sessão e o contexto que autorizam a leitura.
class RecentRequest<K extends Object, T> {
  RecentRequest(this.lifetime);
  final Duration lifetime;
  K? _key;
  Future<T>? _request;
  Stopwatch? _age;

  Future<T> run(K key, Future<T> Function() fetch, {bool force = false}) {
    final request = _request;
    final age = _age;
    if (_key == key &&
        request != null &&
        (age == null || (!force && age.elapsed < lifetime))) {
      return request;
    }
    _key = key;
    _age = null;
    final next = Future<T>.sync(fetch);
    _request = next;
    next.then<void>(
      (_) {
        if (identical(next, _request)) _age = Stopwatch()..start();
      },
      onError: (Object error) {
        if (identical(next, _request)) _request = null;
      },
    );
    return next;
  }
}
