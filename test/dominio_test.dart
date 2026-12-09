import 'package:flutter_test/flutter_test.dart';
import 'package:ygm_croches/dominio/dia.dart';
import 'package:ygm_croches/dominio/dinheiro.dart';
import 'package:ygm_croches/dominio/painel.dart';
import 'package:ygm_croches/dominio/resumo.dart';
import 'package:ygm_croches/dominio/status.dart';
import 'package:ygm_croches/dominio/whatsapp.dart';

int d(int a, int m, int dia) => diaDe(DateTime(a, m, dia));

void main() {
  group('Resumo financeiro e dinheiro', () {
    // Critério 1
    test('material pago pela cliente mais mão de obra, ganho e a receber', () {
      final r = ResumoFinanceiro.de(itens: [(2.0, 1500), (1.0, 1250)], maoDeObraCentavos: 18000, pagamentosCentavos: [10000]);
      expect(r.materialCentavos, 4250);
      expect(r.totalCentavos, 22250);
      expect(r.ganhoCentavos, 18000);
      expect(r.aReceberCentavos, 12250);
      expect(Dinheiro.formatar(r.totalCentavos), 'R\$ 222,50');
      expect(Dinheiro.formatar(r.aReceberCentavos), 'R\$ 122,50');
    });

    test('pagamento a mais não gera a receber negativo', () {
      expect(ResumoFinanceiro.de(itens: [(1.0, 1000)], maoDeObraCentavos: 2000, pagamentosCentavos: [5000]).aReceberCentavos, 0);
    });

    test('quantidade fracionada arredonda ao centavo', () {
      expect(Dinheiro.custoItem(0.333, 2500), 833); // 8,325 -> 8,33
      expect(Dinheiro.custoItem(1.005, 100), 101); // sem erro de ponto flutuante
      expect(Dinheiro.custoItem(3, 1500), 4500);
    });

    test('formata e interpreta valores em reais', () {
      expect(Dinheiro.formatar(123456), 'R\$ 1.234,56');
      expect(Dinheiro.formatar(123456789), 'R\$ 1.234.567,89');
      expect(Dinheiro.formatar(5), 'R\$ 0,05');
      expect(Dinheiro.formatar(-1500), '-R\$ 15,00');
      expect(Dinheiro.parse('180'), 18000);
      expect(Dinheiro.parse('180,5'), 18050);
      expect(Dinheiro.parse('1.234,56'), 123456);
      expect(Dinheiro.parse('R\$ 12,50'), 1250);
      expect(Dinheiro.parse('12.50'), 1250);
      expect(Dinheiro.parse('1.000'), 100000);
      expect(Dinheiro.parse('1,005'), 101);
      expect(Dinheiro.parse('abc'), isNull);
      expect(Dinheiro.parse('-5'), isNull);
      expect(Dinheiro.parse(''), isNull);
      expect(Dinheiro.semSimbolo(18000), '180,00');
    });
  });

  group('Painel e lembretes', () {
    final hoje = d(2026, 1, 28); // perto da virada de mês

    PedidoPainel p(int id, StatusPedido s, int? entrega, {int? entregueEm, int mo = 10000, int pago = 0}) => PedidoPainel(
          id: id,
          titulo: 'Peça $id',
          cliente: 'Cliente',
          telefone: '',
          status: s,
          entrega: entrega,
          entregueEm: entregueEm,
          resumo: ResumoFinanceiro(materialCentavos: 5000, maoDeObraCentavos: mo, pagoCentavos: pago),
        );

    // Critério 4
    test('classifica atrasados e próximos 7 dias atravessando o mês', () {
      final pedidos = [
        p(1, StatusPedido.EM_PRODUCAO, d(2026, 1, 27)),
        p(2, StatusPedido.APROVADO, hoje),
        p(3, StatusPedido.PRONTO, d(2026, 2, 4)), // +7 (limite, fevereiro)
        p(4, StatusPedido.APROVADO, d(2026, 2, 5)), // +8, fora
        p(5, StatusPedido.ORCAMENTO, d(2026, 1, 20)),
        p(6, StatusPedido.ENTREGUE, d(2026, 1, 20), entregueEm: d(2026, 1, 21)),
        p(7, StatusPedido.CANCELADO, d(2026, 1, 29)),
        p(8, StatusPedido.APROVADO, null),
      ];
      final painel = montarPainel(pedidos, hoje);
      expect(painel.atrasados.map((e) => e.id), [1]);
      expect(painel.proximos.map((e) => e.id), [2, 3]);
      expect(painel.orcamentosAbertos, 1);
    });

    test('a receber soma só pedidos combinados e ganho do mês só entregues no mês', () {
      final pedidos = [
        p(1, StatusPedido.APROVADO, hoje, pago: 3000),
        p(2, StatusPedido.ORCAMENTO, hoje),
        p(3, StatusPedido.CANCELADO, hoje),
        p(4, StatusPedido.ENTREGUE, hoje, entregueEm: d(2026, 1, 2), mo: 20000, pago: 25000),
        p(5, StatusPedido.ENTREGUE, hoje, entregueEm: d(2025, 12, 31), mo: 7000, pago: 12000),
      ];
      final painel = montarPainel(pedidos, hoje);
      expect(painel.aReceberCentavos, 12000);
      expect(painel.ganhoMesCentavos, 20000);
    });

    // Critério 6 (seleção)
    test('lembrete pega ativos até N dias ou atrasados e ignora orçamento, entregue e cancelado', () {
      final pedidos = [
        p(1, StatusPedido.EM_PRODUCAO, hoje - 3),
        p(2, StatusPedido.APROVADO, hoje + 2),
        p(3, StatusPedido.PRONTO, hoje + 3),
        p(4, StatusPedido.ORCAMENTO, hoje),
        p(5, StatusPedido.ENTREGUE, hoje),
        p(6, StatusPedido.CANCELADO, hoje),
        p(7, StatusPedido.APROVADO, null),
      ];
      expect(selecionarLembretes(pedidos, hoje, 2).map((e) => e.id), [1, 2]);
      expect(selecionarLembretes(pedidos, hoje, 0).map((e) => e.id), [1]);
      expect(textoLembrete(pedidos[0], hoje), 'Peça 1 (Cliente): atrasado 3 dia(s)');
      expect(textoLembrete(pedidos[1], hoje), 'Peça 2 (Cliente): entrega em 2 dias');
      expect(textoLembrete(p(9, StatusPedido.APROVADO, hoje), hoje), 'Peça 9 (Cliente): entrega HOJE');
      expect(textoLembrete(p(9, StatusPedido.APROVADO, hoje + 1), hoje), 'Peça 9 (Cliente): entrega amanhã');
    });

    test('dia compatível com LocalDate.toEpochDay() da versão Kotlin', () {
      expect(d(1970, 1, 1), 0);
      expect(d(2026, 12, 7), 20794);
      expect(diaBr(20794), '07/12/2026');
      expect(diaIso(20794), '2026-12-07');
    });
  });

  group('WhatsApp', () {
    // Critério 7
    test('normaliza telefones brasileiros', () {
      expect(WhatsApp.normalizarTelefone('(41) 99999-8888'), '5541999998888');
      expect(WhatsApp.normalizarTelefone('+55 41 99999-8888'), '5541999998888');
      expect(WhatsApp.normalizarTelefone('041 99999 8888'), '5541999998888');
      expect(WhatsApp.normalizarTelefone('41 3333-4444'), '554133334444');
      expect(WhatsApp.normalizarTelefone('99999-8888'), isNull);
      expect(WhatsApp.normalizarTelefone(''), isNull);
    });

    test('link wa.me com texto do orçamento codificado', () {
      const resumo = ResumoFinanceiro(materialCentavos: 4250, maoDeObraCentavos: 18000, pagoCentavos: 10000);
      final texto = WhatsApp.mensagemOrcamento(
        cliente: 'Maria Souza',
        peca: 'Vestido longo',
        itens: const [ItemMensagem('Linha Anne marrom', 3000), ItemMensagem('Botões', 1250)],
        resumo: resumo,
        entrega: d(2026, 12, 20),
      );
      final link = WhatsApp.link('(41) 99999-8888', texto)!;
      expect(link, startsWith('https://wa.me/5541999998888?text='));
      final codificado = link.substring(link.indexOf('text=') + 5);
      expect(link.contains(' ') || codificado.contains('+'), isFalse, reason: 'sem espaço cru nem "+"');
      expect(Uri.decodeComponent(codificado), texto);
      expect(texto, contains('Olá, Maria!'));
      expect(texto, contains('• Linha Anne marrom: R\$ 30,00'));
      expect(texto, contains('Mão de obra: R\$ 180,00'));
      expect(texto, contains('*Total: R\$ 222,50*'));
      expect(texto, contains('A pagar: R\$ 122,50'));
      expect(texto, contains('Previsão de entrega: 20/12/2026'));
    });

    test('sem telefone válido não gera link', () => expect(WhatsApp.link('123', 'oi'), isNull));
  });
}
