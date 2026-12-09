import '../dominio/painel.dart';
import '../dominio/resumo.dart';
import '../dominio/status.dart';

int _int(Object? v) => (v as num).toInt();
int? _intOuNulo(Object? v) => v == null ? null : (v as num).toInt();
double _double(Object? v) => (v as num).toDouble();
String _texto(Object? v) => v as String? ?? '';

class Cliente {
  const Cliente({this.id = 0, required this.nome, this.telefone = '', this.medidas = '', this.observacoes = ''});

  factory Cliente.doBanco(Map<String, Object?> m) => Cliente(
        id: _int(m['id']),
        nome: _texto(m['nome']),
        telefone: _texto(m['telefone']),
        medidas: _texto(m['medidas']),
        observacoes: _texto(m['observacoes']),
      );

  final int id;
  final String nome;
  final String telefone;
  final String medidas;
  final String observacoes;

  Map<String, Object?> paraBanco() =>
      {if (id != 0) 'id': id, 'nome': nome, 'telefone': telefone, 'medidas': medidas, 'observacoes': observacoes};

  Cliente copiar({int? id, String? nome, String? telefone, String? medidas, String? observacoes}) => Cliente(
        id: id ?? this.id,
        nome: nome ?? this.nome,
        telefone: telefone ?? this.telefone,
        medidas: medidas ?? this.medidas,
        observacoes: observacoes ?? this.observacoes,
      );
}

/// Catálogo de materiais: referência de preço e registro opcional de sobras.
class MaterialCatalogo {
  const MaterialCatalogo({
    this.id = 0,
    required this.nome,
    this.marca = '',
    this.cor = '',
    this.unidade = 'novelo',
    this.custoUnitarioCentavos = 0,
    this.quantidadeSobra = 0,
    this.observacoes = '',
  });

  factory MaterialCatalogo.doBanco(Map<String, Object?> m) => MaterialCatalogo(
        id: _int(m['id']),
        nome: _texto(m['nome']),
        marca: _texto(m['marca']),
        cor: _texto(m['cor']),
        unidade: _texto(m['unidade']),
        custoUnitarioCentavos: _int(m['custo_unitario_centavos']),
        quantidadeSobra: _double(m['quantidade_sobra']),
        observacoes: _texto(m['observacoes']),
      );

  final int id;
  final String nome;
  final String marca;
  final String cor;
  final String unidade;
  final int custoUnitarioCentavos;
  final double quantidadeSobra;
  final String observacoes;

  /// "Nome · Marca · Cor" sem partes vazias.
  String get descricaoCompleta => [nome, marca, cor].where((s) => s.trim().isNotEmpty).join(' · ');

  Map<String, Object?> paraBanco() => {
        if (id != 0) 'id': id,
        'nome': nome,
        'marca': marca,
        'cor': cor,
        'unidade': unidade,
        'custo_unitario_centavos': custoUnitarioCentavos,
        'quantidade_sobra': quantidadeSobra,
        'observacoes': observacoes,
      };
}

class Pedido {
  const Pedido({
    this.id = 0,
    required this.clienteId,
    required this.titulo,
    this.descricao = '',
    this.status = StatusPedido.ORCAMENTO,
    required this.dataPedido,
    this.dataEntrega,
    this.entregueEm,
    this.maoDeObraCentavos = 0,
    this.observacoes = '',
  });

  factory Pedido.doBanco(Map<String, Object?> m) => Pedido(
        id: _int(m['id']),
        clienteId: _int(m['cliente_id']),
        titulo: _texto(m['titulo']),
        descricao: _texto(m['descricao']),
        status: StatusPedido.doBanco(m['status'] as String),
        dataPedido: _int(m['data_pedido']),
        dataEntrega: _intOuNulo(m['data_entrega']),
        entregueEm: _intOuNulo(m['entregue_em']),
        maoDeObraCentavos: _int(m['mao_de_obra_centavos']),
        observacoes: _texto(m['observacoes']),
      );

  final int id;
  final int clienteId;
  final String titulo;
  final String descricao;
  final StatusPedido status;

  /// Datas guardadas como dia (epochDay), sem hora.
  final int dataPedido;
  final int? dataEntrega;
  final int? entregueEm;
  final int maoDeObraCentavos;
  final String observacoes;

  Map<String, Object?> paraBanco() => {
        if (id != 0) 'id': id,
        'cliente_id': clienteId,
        'titulo': titulo,
        'descricao': descricao,
        'status': status.name,
        'data_pedido': dataPedido,
        'data_entrega': dataEntrega,
        'entregue_em': entregueEm,
        'mao_de_obra_centavos': maoDeObraCentavos,
        'observacoes': observacoes,
      };

  /// Copia o pedido. Para datas anuláveis, passe a função (ex.: `dataEntrega: () => null`).
  Pedido copiar({
    int? clienteId,
    String? titulo,
    String? descricao,
    StatusPedido? status,
    int? Function()? dataEntrega,
    int? Function()? entregueEm,
    int? maoDeObraCentavos,
    String? observacoes,
  }) =>
      Pedido(
        id: id,
        clienteId: clienteId ?? this.clienteId,
        titulo: titulo ?? this.titulo,
        descricao: descricao ?? this.descricao,
        status: status ?? this.status,
        dataPedido: dataPedido,
        dataEntrega: dataEntrega != null ? dataEntrega() : this.dataEntrega,
        entregueEm: entregueEm != null ? entregueEm() : this.entregueEm,
        maoDeObraCentavos: maoDeObraCentavos ?? this.maoDeObraCentavos,
        observacoes: observacoes ?? this.observacoes,
      );
}

/// Material usado num pedido. Descrição, unidade e custo são copiados do catálogo no momento
/// do lançamento, para que mudanças de preço não alterem pedidos já registrados.
class PedidoMaterial {
  const PedidoMaterial({
    this.id = 0,
    required this.pedidoId,
    this.materialId,
    required this.descricao,
    this.quantidade = 1,
    this.unidade = 'novelo',
    required this.custoUnitarioCentavos,
    this.comprado = false,
  });

  factory PedidoMaterial.doBanco(Map<String, Object?> m) => PedidoMaterial(
        id: _int(m['id']),
        pedidoId: _int(m['pedido_id']),
        materialId: _intOuNulo(m['material_id']),
        descricao: _texto(m['descricao']),
        quantidade: _double(m['quantidade']),
        unidade: _texto(m['unidade']),
        custoUnitarioCentavos: _int(m['custo_unitario_centavos']),
        comprado: _int(m['comprado']) != 0,
      );

  final int id;
  final int pedidoId;
  final int? materialId;
  final String descricao;
  final double quantidade;
  final String unidade;
  final int custoUnitarioCentavos;
  final bool comprado;

  Map<String, Object?> paraBanco() => {
        if (id != 0) 'id': id,
        'pedido_id': pedidoId,
        'material_id': materialId,
        'descricao': descricao,
        'quantidade': quantidade,
        'unidade': unidade,
        'custo_unitario_centavos': custoUnitarioCentavos,
        'comprado': comprado ? 1 : 0,
      };
}

class Pagamento {
  const Pagamento({this.id = 0, required this.pedidoId, required this.valorCentavos, required this.data, this.forma = 'Pix'});

  factory Pagamento.doBanco(Map<String, Object?> m) => Pagamento(
        id: _int(m['id']),
        pedidoId: _int(m['pedido_id']),
        valorCentavos: _int(m['valor_centavos']),
        data: _int(m['data']),
        forma: _texto(m['forma']),
      );

  final int id;
  final int pedidoId;
  final int valorCentavos;
  final int data;
  final String forma;

  Map<String, Object?> paraBanco() =>
      {if (id != 0) 'id': id, 'pedido_id': pedidoId, 'valor_centavos': valorCentavos, 'data': data, 'forma': forma};
}

/// Pedido com a cliente, os materiais e os pagamentos.
class PedidoCompleto {
  const PedidoCompleto({required this.pedido, required this.cliente, required this.materiais, required this.pagamentos});

  final Pedido pedido;
  final Cliente cliente;
  final List<PedidoMaterial> materiais;
  final List<Pagamento> pagamentos;

  ResumoFinanceiro get resumo => ResumoFinanceiro.de(
        itens: [for (final m in materiais) (m.quantidade, m.custoUnitarioCentavos)],
        maoDeObraCentavos: pedido.maoDeObraCentavos,
        pagamentosCentavos: [for (final p in pagamentos) p.valorCentavos],
      );

  PedidoPainel paraPainel() => PedidoPainel(
        id: pedido.id,
        titulo: pedido.titulo,
        cliente: cliente.nome,
        telefone: cliente.telefone,
        status: pedido.status,
        entrega: pedido.dataEntrega,
        entregueEm: pedido.entregueEm,
        resumo: resumo,
      );
}

/// Linha da lista de compras: material ainda não comprado de um pedido aprovado.
class ItemCompra {
  const ItemCompra({
    required this.id,
    required this.pedidoId,
    required this.titulo,
    required this.cliente,
    required this.descricao,
    required this.quantidade,
    required this.unidade,
    required this.custoUnitarioCentavos,
    required this.dataEntrega,
  });

  factory ItemCompra.doBanco(Map<String, Object?> m) => ItemCompra(
        id: _int(m['id']),
        pedidoId: _int(m['pedido_id']),
        titulo: _texto(m['titulo']),
        cliente: _texto(m['cliente']),
        descricao: _texto(m['descricao']),
        quantidade: _double(m['quantidade']),
        unidade: _texto(m['unidade']),
        custoUnitarioCentavos: _int(m['custo_unitario_centavos']),
        dataEntrega: _intOuNulo(m['data_entrega']),
      );

  final int id;
  final int pedidoId;
  final String titulo;
  final String cliente;
  final String descricao;
  final double quantidade;
  final String unidade;
  final int custoUnitarioCentavos;
  final int? dataEntrega;
}
