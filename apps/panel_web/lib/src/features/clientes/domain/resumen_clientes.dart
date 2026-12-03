import 'package:core/core.dart';

import '../../../shared/zona_horaria.dart';

/// Lo que compró un cliente, para la lista de Clientes.
class ActividadCliente {
  const ActividadCliente({
    this.ultimoPedido,
    this.comprasAnioCentimos = 0,
    this.pedidosAnio = 0,
  });

  static const ninguna = ActividadCliente();

  /// Su compra más reciente dentro de lo que se leyó, o null.
  final DateTime? ultimoPedido;
  final int comprasAnioCentimos;
  final int pedidosAnio;
}

/// Resumen de los clientes del distribuidor: cuántos compran y cuánto.
/// "Compra" es un pedido no cancelado, igual que en Dashboard y Reportes.
class ResumenClientes {
  const ResumenClientes({
    required this.anio,
    required this.porCliente,
    required this.compraron30,
    required this.sinComprar30,
    this.ticketMesCentimos,
    this.ticketMesAnteriorCentimos,
  });

  static const vacio = ResumenClientes(
    anio: 0,
    porCliente: {},
    compraron30: 0,
    sinComprar30: 0,
  );

  /// Año (del distribuidor) al que se refieren las compras.
  final int anio;
  final Map<String, ActividadCliente> porCliente;

  /// Clientes que compraron en los últimos [diasParaActivo] días.
  final int compraron30;

  /// Clientes activos que no compraron en ese tiempo (o nunca).
  final int sinComprar30;

  /// Venta promedio por pedido de este mes; null si no hubo pedidos.
  final int? ticketMesCentimos;

  /// La del mes anterior completo; null si no hubo pedidos.
  final int? ticketMesAnteriorCentimos;

  ActividadCliente de(String clienteId) =>
      porCliente[clienteId] ?? ActividadCliente.ninguna;
}

/// Días sin comprar a partir de los cuales un cliente deja de contar como
/// activo.
const diasParaActivo = 30;

/// Desde cuándo hay que leer pedidos para armar el resumen: lo que empiece
/// antes entre el año en curso y el mes anterior (en enero, diciembre).
DateTime inicioDelResumenClientes(DateTime ahora) {
  final pared = horaDistribuidor(ahora);
  final anio = instanteDistribuidor(pared.year);
  final mesAnterior = instanteDistribuidor(pared.year, pared.month - 1);
  return mesAnterior.isBefore(anio) ? mesAnterior : anio;
}

/// Días de calendario (del distribuidor) entre [momento] y [ahora]: 0 si
/// fue hoy, 1 si fue ayer.
int diasDesde(DateTime momento, DateTime ahora) =>
    diaDistribuidor(ahora).difference(diaDistribuidor(momento)).inDays;

/// "Hoy", "Ayer" o "Hace N días" desde [momento].
String haceCuanto(DateTime momento, DateTime ahora) {
  final dias = diasDesde(momento, ahora);
  return switch (dias) {
    <= 0 => 'Hoy',
    1 => 'Ayer',
    _ => 'Hace $dias días',
  };
}

/// Resumen de [clientes] con los [pedidos] leídos desde
/// [inicioDelResumenClientes], en el momento [ahora].
ResumenClientes resumirClientes(
  List<ClienteNegocio> clientes,
  List<Pedido> pedidos,
  DateTime ahora,
) {
  final pared = horaDistribuidor(ahora);
  final inicioAnio = instanteDistribuidor(pared.year);
  final inicioMes = instanteDistribuidor(pared.year, pared.month);
  final inicioMesAnterior = instanteDistribuidor(pared.year, pared.month - 1);

  final ultimo = <String, DateTime>{};
  final compras = <String, int>{};
  final cuantos = <String, int>{};
  var ventasMes = 0;
  var pedidosMes = 0;
  var ventasAnterior = 0;
  var pedidosAnterior = 0;

  for (final p in pedidos) {
    if (p.estado == EstadoPedido.cancelado) continue;
    final creado = p.creadoEn;
    final previo = ultimo[p.clienteId];
    if (previo == null || creado.isAfter(previo)) ultimo[p.clienteId] = creado;
    if (!creado.isBefore(inicioAnio)) {
      compras[p.clienteId] = (compras[p.clienteId] ?? 0) + p.totalCentimos;
      cuantos[p.clienteId] = (cuantos[p.clienteId] ?? 0) + 1;
    }
    if (!creado.isBefore(inicioMes)) {
      ventasMes += p.totalCentimos;
      pedidosMes++;
    } else if (!creado.isBefore(inicioMesAnterior)) {
      ventasAnterior += p.totalCentimos;
      pedidosAnterior++;
    }
  }

  bool comproHacePoco(String id) {
    final fecha = ultimo[id];
    return fecha != null && diasDesde(fecha, ahora) <= diasParaActivo;
  }

  return ResumenClientes(
    anio: pared.year,
    porCliente: {
      for (final id in ultimo.keys)
        id: ActividadCliente(
          ultimoPedido: ultimo[id],
          comprasAnioCentimos: compras[id] ?? 0,
          pedidosAnio: cuantos[id] ?? 0,
        ),
    },
    compraron30: clientes.where((c) => comproHacePoco(c.id)).length,
    sinComprar30: clientes
        .where((c) => c.activo && !comproHacePoco(c.id))
        .length,
    ticketMesCentimos: pedidosMes == 0
        ? null
        : (ventasMes / pedidosMes).round(),
    ticketMesAnteriorCentimos: pedidosAnterior == 0
        ? null
        : (ventasAnterior / pedidosAnterior).round(),
  );
}

/// Variación de [actual] frente a [anterior], en porcentaje entero (puede
/// ser negativo); null si no hay con qué comparar.
int? variacionPorcentual(int? actual, int? anterior) {
  if (actual == null || anterior == null || anterior <= 0) return null;
  return ((actual - anterior) * 100 / anterior).round();
}

/// Historial de compras de un cliente, para su ficha.
class HistorialCliente {
  const HistorialCliente({
    required this.anio,
    required this.comprasAnioCentimos,
    required this.comprasAnioAnteriorCentimos,
    required this.pedidosAnio,
    required this.pedidosAnioAnterior,
    this.diasEntrePedidos,
    this.ultimo,
  });

  final int anio;
  final int comprasAnioCentimos;

  /// Compras del año anterior **hasta la misma fecha**, para comparar parejo.
  final int comprasAnioAnteriorCentimos;
  final int pedidosAnio;
  final int pedidosAnioAnterior;

  /// Cada cuántos días pide, en promedio, este año; null con menos de dos
  /// pedidos.
  final int? diasEntrePedidos;

  /// Su compra más reciente (no cancelada), de cualquier año.
  final Pedido? ultimo;

  int? get ticketCentimos =>
      pedidosAnio == 0 ? null : (comprasAnioCentimos / pedidosAnio).round();

  int? get ticketAnteriorCentimos => pedidosAnioAnterior == 0
      ? null
      : (comprasAnioAnteriorCentimos / pedidosAnioAnterior).round();
}

/// Historial a partir de **todos** los [pedidos] del cliente.
HistorialCliente historialDe(List<Pedido> pedidos, DateTime ahora) {
  final pared = horaDistribuidor(ahora);
  final inicioAnio = instanteDistribuidor(pared.year);
  final inicioAnterior = instanteDistribuidor(pared.year - 1);
  // El mismo momento del año pasado.
  final topeAnterior = instanteDistribuidor(
    pared.year - 1,
    pared.month,
    pared.day,
    pared.hour,
    pared.minute,
  );

  var compras = 0;
  var cuantos = 0;
  var comprasAnterior = 0;
  var cuantosAnterior = 0;
  DateTime? primeroDelAnio;
  Pedido? ultimo;
  for (final p in pedidos) {
    if (p.estado == EstadoPedido.cancelado) continue;
    final creado = p.creadoEn;
    if (ultimo == null || creado.isAfter(ultimo.creadoEn)) ultimo = p;
    if (!creado.isBefore(inicioAnio)) {
      compras += p.totalCentimos;
      cuantos++;
      if (primeroDelAnio == null || creado.isBefore(primeroDelAnio)) {
        primeroDelAnio = creado;
      }
    } else if (!creado.isBefore(inicioAnterior) &&
        !creado.isAfter(topeAnterior)) {
      comprasAnterior += p.totalCentimos;
      cuantosAnterior++;
    }
  }

  int? cada;
  if (cuantos >= 2 && primeroDelAnio != null && ultimo != null) {
    final dias = diasDesde(primeroDelAnio, ultimo.creadoEn);
    final promedio = (dias / (cuantos - 1)).round();
    cada = promedio < 1 ? 1 : promedio;
  }

  return HistorialCliente(
    anio: pared.year,
    comprasAnioCentimos: compras,
    comprasAnioAnteriorCentimos: comprasAnterior,
    pedidosAnio: cuantos,
    pedidosAnioAnterior: cuantosAnterior,
    diasEntrePedidos: cada,
    ultimo: ultimo,
  );
}

/// Compras (pedidos no cancelados) de cada mes de [anio], de enero a
/// diciembre, en céntimos.
List<int> comprasPorMes(List<Pedido> pedidos, int anio) {
  final meses = List.filled(12, 0);
  for (final p in pedidos) {
    if (p.estado == EstadoPedido.cancelado) continue;
    final pared = horaDistribuidor(p.creadoEn);
    if (pared.year == anio) meses[pared.month - 1] += p.totalCentimos;
  }
  return meses;
}

/// Años en que el cliente compró, del más reciente al más antiguo; siempre
/// incluye el año en curso.
List<int> aniosConCompras(List<Pedido> pedidos, DateTime ahora) {
  final anios = {horaDistribuidor(ahora).year};
  for (final p in pedidos) {
    if (p.estado == EstadoPedido.cancelado) continue;
    anios.add(horaDistribuidor(p.creadoEn).year);
  }
  return anios.toList()..sort((a, b) => b.compareTo(a));
}

/// Un producto de los que más compra el cliente.
class ProductoComprado {
  const ProductoComprado({
    required this.productoId,
    required this.nombre,
    required this.centimos,
    required this.unidades,
  });

  final String productoId;
  final String nombre;
  final int centimos;

  /// En unidades base (botellas, kg…).
  final int unidades;
}

/// Los [cuantos] productos en que el cliente gastó más durante [anio], de
/// mayor a menor. Necesita los pedidos **con sus líneas**.
List<ProductoComprado> loQueMasCompra(
  List<Pedido> pedidos,
  int anio, {
  int cuantos = 5,
}) {
  final centimos = <String, int>{};
  final unidades = <String, int>{};
  final nombres = <String, String>{};
  for (final p in pedidos) {
    if (p.estado == EstadoPedido.cancelado) continue;
    if (horaDistribuidor(p.creadoEn).year != anio) continue;
    for (final item in p.items) {
      final id = item.productoId;
      nombres.putIfAbsent(id, () => item.nombreProducto);
      centimos[id] = (centimos[id] ?? 0) + item.subtotalCentimos;
      unidades[id] = (unidades[id] ?? 0) + item.cantidad * item.factor;
    }
  }
  final lista =
      [
        for (final id in centimos.keys)
          ProductoComprado(
            productoId: id,
            nombre: nombres[id]!,
            centimos: centimos[id]!,
            unidades: unidades[id]!,
          ),
      ]..sort((a, b) {
        final porMonto = b.centimos.compareTo(a.centimos);
        return porMonto != 0 ? porMonto : a.nombre.compareTo(b.nombre);
      });
  return lista.take(cuantos).toList();
}
