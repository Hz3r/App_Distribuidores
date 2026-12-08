import 'package:core/core.dart';

import '../../clientes/domain/cliente_exportado.dart';
import 'periodo.dart';

/// Genera y descarga los archivos del panel. Cada método devuelve `false` si
/// la persona canceló al elegir dónde guardar (en el celular), y lanza si el
/// archivo no se pudo generar o guardar.
abstract interface class Exportador {
  /// Excel con los pedidos del periodo: una hoja con un pedido por fila y
  /// otra con el detalle por producto.
  Future<bool> exportarPedidos({
    required List<Pedido> pedidos,
    required Map<String, String> nombreCliente,
    required Periodo periodo,
  });

  /// Excel con los clientes y sus compras de [anio]. [dia] es el día de
  /// hoy en el distribuidor, para el nombre del archivo.
  Future<bool> exportarClientes({
    required List<ClienteExportado> clientes,
    required int anio,
    required DateTime dia,
  });

  /// Guía del pedido en PDF, para imprimir o enviar. Es un documento
  /// interno, no un comprobante de pago.
  Future<bool> descargarGuia({
    required Pedido pedido,
    required Distribuidor distribuidor,
    ClienteNegocio? cliente,
  });
}
