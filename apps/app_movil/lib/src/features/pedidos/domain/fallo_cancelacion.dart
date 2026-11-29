import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

/// Aviso cuando la base rechaza la cancelación porque el pedido ya cambió de
/// estado (`P0006`, `42501` o `P0002`).
const avisoNoSePuedeCancelar = 'El pedido ya no se puede cancelar.';

/// Aviso ante cualquier otro fallo al cancelar.
const avisoCancelacionFallida = 'No se pudo cancelar. Inténtalo de nuevo.';

/// Aviso cuando el pedido se canceló.
const avisoPedidoCancelado = 'Pedido cancelado.';

/// La base dijo que el pedido ya no se puede cancelar: `P0006` (la
/// transición no es válida desde su estado actual), `42501` (el cliente solo
/// cancela desde `recibido`; el distribuidor ya lo confirmó) o `P0002` (el
/// pedido ya no es visible).
const _codigosCancelacionRechazada = {'P0006', '42501', 'P0002'};

bool esCancelacionRechazada(Object error) =>
    error is PostgrestException &&
    _codigosCancelacionRechazada.contains(error.code);
