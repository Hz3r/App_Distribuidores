import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

/// Aviso cuando la base rechaza la cancelación porque el pedido ya cambió de
/// estado (`P0006`).
const avisoNoSePuedeCancelar = 'El pedido ya no se puede cancelar.';

/// Aviso ante cualquier otro fallo al cancelar.
const avisoCancelacionFallida = 'No se pudo cancelar. Inténtalo de nuevo.';

/// Aviso cuando el pedido se canceló.
const avisoPedidoCancelado = 'Pedido cancelado.';

/// La base dijo que el pedido ya no se puede cancelar (`P0006`: la
/// transición no es válida desde su estado actual).
bool esCancelacionRechazada(Object error) =>
    error is PostgrestException && error.code == 'P0006';
