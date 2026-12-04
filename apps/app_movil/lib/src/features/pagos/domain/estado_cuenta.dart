import 'package:core/core.dart';

import '../../../shared/fechas.dart';
import '../../carrito/domain/opciones_pedido.dart';
import '../../inicio/domain/resumen_compras.dart' show desfaseZonaDistribuidor;

/// Lo que la bodega debe, calculado de los saldos de sus pedidos (la misma
/// fuente que usa `crear_pedido` para el crédito). Lógica pura: sin Flutter
/// ni Supabase. Montos en céntimos.
class EstadoCuenta {
  const EstadoCuenta({
    required this.deudaCentimos,
    required this.vencidoCentimos,
    required this.porPagarAlRecibirCentimos,
    required this.creditoHabilitado,
    required this.creditoUsadoCentimos,
    required this.limiteCreditoCentimos,
    required this.creditoDisponibleCentimos,
    required this.porPagar,
  });

  /// Saldo de los pedidos entregados, a contado o a crédito.
  final int deudaCentimos;

  /// Parte de [deudaCentimos] de pedidos a crédito con `vence_en` anterior a
  /// hoy.
  final int vencidoCentimos;

  /// Saldo de los pedidos todavía no entregados, a contado.
  final int porPagarAlRecibirCentimos;

  /// La bodega puede pedir a crédito.
  final bool creditoHabilitado;

  /// Saldo de los pedidos a crédito, entregados o no.
  final int creditoUsadoCentimos;

  /// `null` sin crédito habilitado o sin límite.
  final int? limiteCreditoCentimos;

  /// `null` sin crédito habilitado o sin límite; `0` con el crédito
  /// bloqueado ([creditoBloqueado]).
  final int? creditoDisponibleCentimos;

  /// Con crédito habilitado y deuda vencida: `crear_pedido` rechaza todo
  /// pedido a crédito (aunque el límite alcance) hasta que se pague.
  bool get creditoBloqueado => creditoHabilitado && vencidoCentimos > 0;

  /// Los pedidos con saldo, en el orden en que se muestran: vencidos primero,
  /// luego por `vence_en` (sin fecha al final) y luego por creación.
  final List<Pedido> porPagar;

  /// Sin deuda y sin pedidos por pagar.
  bool get alDia => deudaCentimos == 0 && porPagar.isEmpty;
}

/// Calcula el [EstadoCuenta] de [bodega] con [pedidosConSaldo]. Ignora los
/// pedidos cancelados o sin saldo aunque lleguen. [ahora] y [desfaseZona]
/// fijan qué día es hoy para el vencimiento.
EstadoCuenta calcularEstadoCuenta({
  required List<Pedido> pedidosConSaldo,
  required ClienteNegocio? bodega,
  required DateTime ahora,
  Duration desfaseZona = desfaseZonaDistribuidor,
}) {
  final pedidos = [
    for (final p in pedidosConSaldo)
      if (p.estado != EstadoPedido.cancelado && p.saldoPendienteCentimos > 0) p,
  ];
  var deuda = 0;
  var vencido = 0;
  var porPagarAlRecibir = 0;
  var creditoUsado = 0;
  for (final p in pedidos) {
    final saldo = p.saldoPendienteCentimos;
    final entregado = p.estado == EstadoPedido.entregado;
    if (entregado) deuda += saldo;
    if (estaVencido(p, ahora: ahora, desfaseZona: desfaseZona)) {
      vencido += saldo;
    }
    if (!entregado && p.condicionPago == CondicionPago.contado) {
      porPagarAlRecibir += saldo;
    }
    if (p.condicionPago == CondicionPago.credito) creditoUsado += saldo;
  }

  final conCredito = bodega != null && bodega.creditoHabilitado;
  // Con deuda vencida la base no deja pedir a crédito: no queda disponible.
  final disponible = conCredito && vencido > 0
      ? 0
      : creditoDisponible(bodega: bodega, deudaCentimos: creditoUsado);

  // `sort` no es estable: el desempate final por número y id lo vuelve
  // determinista.
  final porPagar = [...pedidos]
    ..sort((a, b) {
      final vencidoA = estaVencido(a, ahora: ahora, desfaseZona: desfaseZona);
      final vencidoB = estaVencido(b, ahora: ahora, desfaseZona: desfaseZona);
      if (vencidoA != vencidoB) return vencidoA ? -1 : 1;
      final venceA = a.venceEn;
      final venceB = b.venceEn;
      if (venceA != null && venceB != null) {
        final porFecha = _soloDia(venceA).compareTo(_soloDia(venceB));
        if (porFecha != 0) return porFecha;
      } else if (venceA != null || venceB != null) {
        return venceA != null ? -1 : 1;
      }
      final porCreacion = a.creadoEn.compareTo(b.creadoEn);
      if (porCreacion != 0) return porCreacion;
      return a.id.compareTo(b.id);
    });

  return EstadoCuenta(
    deudaCentimos: deuda,
    vencidoCentimos: vencido,
    porPagarAlRecibirCentimos: porPagarAlRecibir,
    creditoHabilitado: conCredito,
    creditoUsadoCentimos: creditoUsado,
    limiteCreditoCentimos: conCredito ? bodega.limiteCreditoCentimos : null,
    creditoDisponibleCentimos: disponible,
    porPagar: porPagar,
  );
}

/// Entregado, a crédito y con `vence_en` anterior a hoy (en la zona del
/// distribuidor).
bool estaVencido(
  Pedido p, {
  required DateTime ahora,
  Duration desfaseZona = desfaseZonaDistribuidor,
}) {
  final vence = p.venceEn;
  if (p.estado != EstadoPedido.entregado ||
      p.condicionPago != CondicionPago.credito ||
      vence == null) {
    return false;
  }
  return _soloDia(vence).isBefore(_hoy(ahora, desfaseZona));
}

/// Cuándo se paga un pedido con saldo: "Por pagar al recibir", "Vence 5 dic",
/// "Vence hoy", "Vencido hace 3 días"...
String textoVencimiento(
  Pedido p, {
  required DateTime ahora,
  Duration desfaseZona = desfaseZonaDistribuidor,
}) {
  final credito = p.condicionPago == CondicionPago.credito;
  if (p.estado != EstadoPedido.entregado) {
    if (!credito) return 'Por pagar al recibir';
    final plazo = p.plazoCreditoDias;
    if (plazo == null) return 'A crédito';
    return 'Vence al entregar + $plazo ${plazo == 1 ? 'día' : 'días'}';
  }
  if (!credito) return 'Pago pendiente';
  final vence = p.venceEn;
  if (vence == null) return 'A crédito';
  final dias = _hoy(ahora, desfaseZona).difference(_soloDia(vence)).inDays;
  if (dias > 0) return 'Vencido hace $dias ${dias == 1 ? 'día' : 'días'}';
  if (dias == 0) return 'Vence hoy';
  return 'Vence ${fechaDia(vence, ahora: ahora)}';
}

/// "Efectivo", "Yape / Plin" o "Transferencia".
String textoMetodo(MetodoPago metodo) => switch (metodo) {
  MetodoPago.efectivo => 'Efectivo',
  MetodoPago.billeteraDigital => 'Yape / Plin',
  MetodoPago.transferencia => 'Transferencia',
};

/// El día de [fecha] (una `date`) sin hora ni zona: su día, mes y año tal
/// cual, como medianoche UTC.
DateTime _soloDia(DateTime fecha) =>
    DateTime.utc(fecha.year, fecha.month, fecha.day);

/// El día de hoy en la zona del distribuidor, como medianoche UTC.
DateTime _hoy(DateTime ahora, Duration desfaseZona) =>
    _soloDia(ahora.toUtc().add(desfaseZona));
