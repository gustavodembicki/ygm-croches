// ignore_for_file: constant_identifier_names
/// Ciclo de vida de um pedido. Um orçamento é um pedido ainda não aprovado.
/// O [name] de cada valor é o texto gravado no banco (mesmo da versão Kotlin).
enum StatusPedido {
  ORCAMENTO('Orçamento', false),
  APROVADO('Aprovado', true),
  EM_PRODUCAO('Em produção', true),
  PRONTO('Pronto', true),
  ENTREGUE('Entregue', false),
  CANCELADO('Cancelado', false);

  const StatusPedido(this.rotulo, this.ativo);

  final String rotulo;
  final bool ativo;

  /// Pedidos cujo valor já foi combinado com a cliente (entram em "a receber").
  bool get combinado => this != ORCAMENTO && this != CANCELADO;

  static StatusPedido doBanco(String s) => values.byName(s);
}
