import 'package:core/core.dart';

/// Cómo está un paso de la línea de tiempo de un pedido.
enum EstadoPaso { cumplido, siguiente, pendiente, cancelado }

/// Un paso de la línea de tiempo: su [titulo], cuándo ocurrió ([fecha], si se
/// conoce), su [estado] y, en un pedido cancelado, el motivo en [detalle].
class PasoPedido {
  const PasoPedido({
    required this.titulo,
    required this.fecha,
    required this.estado,
    this.detalle,
  });

  final String titulo;
  final DateTime? fecha;
  final EstadoPaso estado;
  final String? detalle;
}

/// La línea de tiempo de [pedido]: Enviado → Confirmado por el distribuidor
/// → En camino (reparto) o Listo para recoger (recojo) → Entregado.
///
/// La fecha de un paso es la del primer evento que llegó a su estado, sin
/// asumir en qué orden vienen los eventos. Un paso anterior al estado actual
/// sin evento propio cuenta como cumplido, sin fecha. En un pedido cancelado
/// solo quedan los pasos cumplidos y un paso final "Cancelado".
List<PasoPedido> lineaDeTiempo(Pedido pedido) {
  final porFecha = [...pedido.eventos]
    ..sort((a, b) => a.creadoEn.compareTo(b.creadoEn));
  PedidoEvento? primero(EstadoPedido estado) {
    for (final e in porFecha) {
      if (e.estadoNuevo == estado) return e;
    }
    return null;
  }

  final recojo = pedido.despacho == DespachoPedido.recojo;
  final pasos = [
    (titulo: 'Enviado', estado: EstadoPedido.recibido),
    (titulo: 'Confirmado por el distribuidor', estado: EstadoPedido.confirmado),
    (
      titulo: recojo ? 'Listo para recoger' : 'En camino',
      estado: recojo ? EstadoPedido.listoRecojo : EstadoPedido.enCamino,
    ),
    (titulo: 'Entregado', estado: EstadoPedido.entregado),
  ];

  final cancelacion = primero(EstadoPedido.cancelado);
  final cancelado = pedido.estado == EstadoPedido.cancelado;

  // Último paso alcanzado (índice en [pasos]). Un pedido cancelado llegó
  // hasta el estado desde el que se canceló; sin ese dato, hasta el último
  // paso con evento.
  final int alcanzado;
  if (cancelado) {
    final anterior = cancelacion?.estadoAnterior;
    alcanzado = anterior != null
        ? _indiceDe(pasos, anterior)
        : _ultimoConEvento(pasos, primero);
  } else {
    alcanzado = _indiceDe(pasos, pedido.estado);
  }

  final resultado = <PasoPedido>[];
  for (var i = 0; i < pasos.length; i++) {
    final paso = pasos[i];
    final evento = primero(paso.estado);
    final fecha = evento?.creadoEn ?? (i == 0 ? pedido.creadoEn : null);
    final cumplido = i <= alcanzado;
    if (cancelado && !cumplido) break;
    resultado.add(
      PasoPedido(
        titulo: paso.titulo,
        fecha: cumplido ? fecha : null,
        estado: cumplido
            ? EstadoPaso.cumplido
            : i == alcanzado + 1
            ? EstadoPaso.siguiente
            : EstadoPaso.pendiente,
      ),
    );
  }
  if (cancelado) {
    resultado.add(
      PasoPedido(
        titulo: 'Cancelado',
        fecha: cancelacion?.creadoEn,
        estado: EstadoPaso.cancelado,
        detalle: pedido.motivoCancelacion,
      ),
    );
  }
  return resultado;
}

/// Índice del paso de [estado]; "listo para recoger" y "en camino" ocupan el
/// mismo lugar. 0 si no es de la línea (un estado inesperado).
int _indiceDe(
  List<({String titulo, EstadoPedido estado})> pasos,
  EstadoPedido estado,
) {
  final enCamino =
      estado == EstadoPedido.enCamino || estado == EstadoPedido.listoRecojo;
  final i = pasos.indexWhere(
    (p) => enCamino
        ? p.estado == EstadoPedido.enCamino ||
              p.estado == EstadoPedido.listoRecojo
        : p.estado == estado,
  );
  return i < 0 ? 0 : i;
}

int _ultimoConEvento(
  List<({String titulo, EstadoPedido estado})> pasos,
  PedidoEvento? Function(EstadoPedido) primero,
) {
  var ultimo = 0;
  for (var i = 0; i < pasos.length; i++) {
    if (primero(pasos[i].estado) != null) ultimo = i;
  }
  return ultimo;
}
