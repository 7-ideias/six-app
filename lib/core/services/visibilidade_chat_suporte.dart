/// Cada tela informa a conversa que o usuário consegue ver neste instante.
class VisibilidadeChatSuporte {
  static final _telas = <String? Function()>{};

  static void registrar(String? Function() conversaVisivel) =>
      _telas.add(conversaVisivel);

  static void remover(String? Function() conversaVisivel) =>
      _telas.remove(conversaVisivel);

  static bool exibindo(String? id) =>
      id != null && _telas.any((conversaVisivel) => conversaVisivel() == id);
}
