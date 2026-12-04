import 'package:core/core.dart';

/// Un pago con el número del pedido al que se aplicó.
typedef PagoRecibido = ({Pago pago, int numeroPedido});

/// Pagos que trae cada página de "Pagos recibidos".
const tamanoPaginaPagos = 30;

/// Lecturas de la deuda y los pagos de una bodega. Solo lectura: los pagos
/// los registra el distribuidor. Las decisiones (qué se debe, qué está
/// vencido) están en `estado_cuenta.dart`, no aquí.
abstract interface class CuentaRepositorio {
  /// Todos los pedidos no cancelados de la bodega [clienteId] en
  /// [distribuidorId] con saldo pendiente, del más antiguo al más reciente.
  Future<List<Pedido>> pedidosConSaldo({
    required String distribuidorId,
    required String clienteId,
  });

  /// Los pagos de la bodega, del más reciente al más antiguo, [cantidad] a
  /// partir del [desde]-ésimo. Incluye los anulados (`anuladoEn`).
  Future<List<PagoRecibido>> pagos({
    required String distribuidorId,
    required String clienteId,
    required int desde,
    int cantidad = tamanoPaginaPagos,
  });

  /// Los pagos del pedido [pedidoId], del más antiguo al más reciente.
  Future<List<Pago>> pagosDePedido({
    required String distribuidorId,
    required String pedidoId,
  });
}
