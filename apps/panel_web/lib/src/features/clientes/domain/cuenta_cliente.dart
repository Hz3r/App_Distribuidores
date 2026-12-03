import 'package:core/core.dart';

import '../../pedidos/domain/flujo_pedido.dart';
import '../../../shared/zona_horaria.dart';

/// Lo que un cliente debe: sus pedidos no cancelados con saldo.
class DeudaCliente {
  const DeudaCliente({
    this.porCobrarCentimos = 0,
    this.vencidoCentimos = 0,
    this.deudaCreditoCentimos = 0,
  });

  static const ninguna = DeudaCliente();

  /// Todo lo que falta cobrarle, al contado y a crédito.
  final int porCobrarCentimos;

  /// La parte a crédito que ya pasó su fecha de pago.
  final int vencidoCentimos;

  /// La parte a crédito: es la que cuenta contra su límite (contrato,
  /// "Reglas de crédito").
  final int deudaCreditoCentimos;

  bool get tieneDeuda => porCobrarCentimos > 0;
  bool get tieneVencido => vencidoCentimos > 0;
}

/// Deuda de [pedidos] (los de un cliente o los de todos), en el momento
/// [ahora]. Los cancelados no cuentan.
DeudaCliente deudaDe(Iterable<Pedido> pedidos, DateTime ahora) {
  var porCobrar = 0;
  var vencido = 0;
  var credito = 0;
  for (final p in pedidos) {
    if (p.estado == EstadoPedido.cancelado) continue;
    final saldo = p.saldoPendienteCentimos;
    if (saldo <= 0) continue;
    porCobrar += saldo;
    if (p.condicionPago == CondicionPago.credito) credito += saldo;
    if (creditoVencido(p, ahora)) vencido += saldo;
  }
  return DeudaCliente(
    porCobrarCentimos: porCobrar,
    vencidoCentimos: vencido,
    deudaCreditoCentimos: credito,
  );
}

/// Deuda de cada cliente que debe algo, a partir de los pedidos con saldo
/// del distribuidor. Los clientes sin deuda no aparecen.
Map<String, DeudaCliente> deudasPorCliente(
  Iterable<Pedido> pedidos,
  DateTime ahora,
) {
  final porCliente = <String, List<Pedido>>{};
  for (final p in pedidos) {
    (porCliente[p.clienteId] ??= []).add(p);
  }
  return {
    for (final MapEntry(key: id, value: suyos) in porCliente.entries)
      if (deudaDe(suyos, ahora) case final deuda when deuda.tieneDeuda)
        id: deuda,
  };
}

/// Crédito de un cliente que compra a crédito.
class CreditoCuenta {
  const CreditoCuenta({
    required this.limiteCentimos,
    required this.usadoCentimos,
    required this.plazoDias,
  });

  final int limiteCentimos;
  final int usadoCentimos;
  final int plazoDias;

  /// Lo que todavía puede comprar a crédito; nunca negativo.
  int get disponibleCentimos =>
      usadoCentimos >= limiteCentimos ? 0 : limiteCentimos - usadoCentimos;

  /// Parte usada del límite, de 0 a 1.
  double get proporcionUsada => limiteCentimos <= 0
      ? 1
      : (usadoCentimos / limiteCentimos).clamp(0, 1).toDouble();
}

/// Resumen de la relación con un cliente: lo que compra y lo que debe.
class CuentaCliente {
  const CuentaCliente({
    required this.comprasMesCentimos,
    required this.pedidosMes,
    required this.comprasTotalCentimos,
    required this.pedidosTotal,
    required this.deuda,
    this.primerPedido,
    this.ultimoPedido,
    this.credito,
  });

  final int comprasMesCentimos;
  final int pedidosMes;
  final int comprasTotalCentimos;
  final int pedidosTotal;
  final DeudaCliente deuda;
  final DateTime? primerPedido;
  final DateTime? ultimoPedido;

  /// Null si el cliente paga al contado.
  final CreditoCuenta? credito;
}

/// Cuenta de [cliente] a partir de todos sus [pedidos], en el momento
/// [ahora]; el mes es el del distribuidor. "Compra" es un pedido no cancelado,
/// igual que en el Dashboard y en Reportes.
CuentaCliente cuentaDe(
  ClienteNegocio cliente,
  List<Pedido> pedidos,
  DateTime ahora,
) {
  final pared = horaDistribuidor(ahora);
  final inicioMes = instanteDistribuidor(pared.year, pared.month);
  var mes = 0;
  var pedidosMes = 0;
  var total = 0;
  var cuantos = 0;
  DateTime? primero;
  DateTime? ultimo;
  for (final p in pedidos) {
    if (p.estado == EstadoPedido.cancelado) continue;
    final creado = p.creadoEn;
    cuantos++;
    total += p.totalCentimos;
    if (!creado.isBefore(inicioMes)) {
      mes += p.totalCentimos;
      pedidosMes++;
    }
    if (primero == null || creado.isBefore(primero)) primero = creado;
    if (ultimo == null || creado.isAfter(ultimo)) ultimo = creado;
  }

  final deuda = deudaDe(pedidos, ahora);
  final limite = cliente.limiteCreditoCentimos;
  final plazo = cliente.plazoCreditoDias;
  return CuentaCliente(
    comprasMesCentimos: mes,
    pedidosMes: pedidosMes,
    comprasTotalCentimos: total,
    pedidosTotal: cuantos,
    deuda: deuda,
    primerPedido: primero,
    ultimoPedido: ultimo,
    credito: cliente.creditoHabilitado && limite != null && plazo != null
        ? CreditoCuenta(
            limiteCentimos: limite,
            usadoCentimos: deuda.deudaCreditoCentimos,
            plazoDias: plazo,
          )
        : null,
  );
}
