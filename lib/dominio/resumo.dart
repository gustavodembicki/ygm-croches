import 'dinheiro.dart';

/// Resumo financeiro de um pedido.
/// Regra do ateliê: a cliente paga o material; o ganho da artesã é a mão de obra.
class ResumoFinanceiro {
  const ResumoFinanceiro({required this.materialCentavos, required this.maoDeObraCentavos, required this.pagoCentavos});

  factory ResumoFinanceiro.de({
    required List<(double quantidade, int custoCentavos)> itens,
    required int maoDeObraCentavos,
    required List<int> pagamentosCentavos,
  }) =>
      ResumoFinanceiro(
        materialCentavos: itens.fold(0, (s, i) => s + Dinheiro.custoItem(i.$1, i.$2)),
        maoDeObraCentavos: maoDeObraCentavos,
        pagoCentavos: pagamentosCentavos.fold(0, (s, v) => s + v),
      );

  final int materialCentavos;
  final int maoDeObraCentavos;
  final int pagoCentavos;

  int get totalCentavos => materialCentavos + maoDeObraCentavos;
  int get aReceberCentavos => totalCentavos - pagoCentavos < 0 ? 0 : totalCentavos - pagoCentavos;
  int get ganhoCentavos => maoDeObraCentavos;

  @override
  bool operator ==(Object other) =>
      other is ResumoFinanceiro &&
      other.materialCentavos == materialCentavos &&
      other.maoDeObraCentavos == maoDeObraCentavos &&
      other.pagoCentavos == pagoCentavos;

  @override
  int get hashCode => Object.hash(materialCentavos, maoDeObraCentavos, pagoCentavos);

  @override
  String toString() => 'ResumoFinanceiro($materialCentavos, $maoDeObraCentavos, $pagoCentavos)';
}
