import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/lectura_vigente.dart';
import '../../carrito/presentation/carrito_providers.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../data/cuenta_repositorio_supabase.dart';
import '../domain/cuenta_repositorio.dart';
import '../domain/estado_cuenta.dart';

part 'cuenta_providers.g.dart';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` de los pagos que construye la
/// implementación de `data`.
@Riverpod(keepAlive: true)
CuentaRepositorio cuentaRepositorio(Ref ref) =>
    CuentaRepositorioSupabase(supabase);

/// Vuelve a pedir la deuda, los pagos y el crédito disponible del carrito de
/// la bodega. [invalidar] es el `invalidate` de un `Ref`, de un `WidgetRef` o
/// de un `ProviderContainer`: `invalidarCuenta(ref.invalidate)`.
void invalidarCuenta(void Function(ProviderOrFamily) invalidar) {
  invalidar(estadoCuentaProvider);
  invalidar(listaPagosProvider);
  invalidar(deudaCreditoProvider);
}

/// Los pedidos con saldo de una bodega, con la identidad para la que se
/// leyeron. Guarda los pedidos tal cual llegaron: el vencido, el orden y los
/// textos dependen de la hora, así que se calculan al mostrarlos con
/// [estadoA] y todo lo que se ve usa la misma hora.
class EstadoCuentaDe {
  const EstadoCuentaDe({
    required this.distribuidorId,
    required this.clienteId,
    required this.pedidos,
    required this.bodega,
  });

  final String distribuidorId;
  final String clienteId;
  final List<Pedido> pedidos;

  /// La bodega (con su crédito) con que se leyó.
  final ClienteNegocio? bodega;

  /// El estado de cuenta si "ahora" es [ahora].
  EstadoCuenta estadoA(DateTime ahora) => calcularEstadoCuenta(
    pedidosConSaldo: pedidos,
    bodega: bodega,
    ahora: ahora,
  );
}

/// Lo que debe la bodega activa: sus pedidos con saldo y el crédito de su
/// membresía (las cifras salen de [EstadoCuentaDe.estadoA]). Se vuelve a
/// leer al cambiar de distribuidor o de bodega y con `ref.invalidate`. Sin
/// una membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.
@Riverpod(retry: sinReintentos)
Future<EstadoCuentaDe> estadoCuenta(Ref ref) async {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  final bodega = ref.watch(
    membresiaActivaProvider.select((m) => m?.clienteNegocio),
  );
  if (distribuidorId == null || clienteId == null) {
    throw StateError('No hay una bodega activa para leer su deuda.');
  }
  final pedidos = await ref
      .watch(cuentaRepositorioProvider)
      .pedidosConSaldo(distribuidorId: distribuidorId, clienteId: clienteId);
  return EstadoCuentaDe(
    distribuidorId: distribuidorId,
    clienteId: clienteId,
    pedidos: pedidos,
    bodega: bodega,
  );
}

/// El estado de cuenta como lo lee la pantalla: la [lectura] de
/// [estadoCuentaProvider] y la [cuenta], solo si es de la bodega activa.
/// Mientras llega la de otra, [cuenta] es `null` y la pantalla dice
/// "cargando" (o el error): nunca muestra la deuda de otro distribuidor.
({AsyncValue<EstadoCuentaDe> lectura, EstadoCuentaDe? cuenta})
observarEstadoCuenta(WidgetRef ref) {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  final lectura = ref.watch(estadoCuentaProvider);
  return (
    lectura: lectura,
    cuenta: lectura.valorVigente(
      (c) => c.distribuidorId == distribuidorId && c.clienteId == clienteId,
    ),
  );
}

/// Las páginas de "Pagos recibidos" cargadas hasta ahora, con la identidad
/// (distribuidor y bodega) con que se pidieron: la pantalla solo las muestra
/// si siguen siendo las actuales (ver [observarPagos]).
class PaginaPagos {
  const PaginaPagos({
    required this.distribuidorId,
    required this.clienteId,
    required this.pagos,
    required this.hayMas,
    this.cargandoMas = false,
  });

  final String distribuidorId;
  final String clienteId;

  /// Del más reciente al más antiguo, sin ids repetidos.
  final List<PagoRecibido> pagos;

  /// La última página llegó completa: puede haber más.
  final bool hayMas;

  /// Se está pidiendo la página siguiente.
  final bool cargandoMas;

  PaginaPagos copyWith({
    List<PagoRecibido>? pagos,
    bool? hayMas,
    bool? cargandoMas,
  }) => PaginaPagos(
    distribuidorId: distribuidorId,
    clienteId: clienteId,
    pagos: pagos ?? this.pagos,
    hayMas: hayMas ?? this.hayMas,
    cargandoMas: cargandoMas ?? this.cargandoMas,
  );
}

/// Los pagos de la bodega activa, de a [tamanoPaginaPagos]. Se vuelve a pedir
/// desde cero al cambiar de distribuidor o de bodega y con `ref.invalidate`.
/// Sin una bodega activa falla con [StateError]. Sin reintentos automáticos.
@Riverpod(retry: sinReintentos)
class ListaPagos extends _$ListaPagos {
  /// Hay una llamada de [cargarMas] en curso. Aparte de
  /// [PaginaPagos.cargandoMas], que un refresco fallido puede dejar
  /// encendido en la página anterior: así "Cargar más" no queda bloqueado.
  bool _enCurso = false;

  @override
  Future<PaginaPagos> build() async {
    final (:distribuidorId, :clienteId) = ref.watch(
      membresiaActivaProvider.select(
        (m) =>
            (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
      ),
    );
    if (distribuidorId == null || clienteId == null) {
      throw StateError('No hay una bodega activa para leer sus pagos.');
    }
    final pagos = await ref
        .watch(cuentaRepositorioProvider)
        .pagos(distribuidorId: distribuidorId, clienteId: clienteId, desde: 0);
    return PaginaPagos(
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      pagos: pagos,
      hayMas: pagos.length >= tamanoPaginaPagos,
    );
  }

  /// Trae la página siguiente y la agrega, sin repetir pagos ya cargados (si
  /// llegó un pago nuevo, el tramo se corre y repite alguno). No hace nada si
  /// ya está cargando o no hay más. Si falla, conserva la lista y devuelve
  /// `false`; si no, `true`.
  Future<bool> cargarMas() async {
    final actual = state.value;
    if (state.isLoading || actual == null) return true;
    if (!actual.hayMas || _enCurso) return true;
    final cargando = actual.copyWith(cargandoMas: true);
    _enCurso = true;
    state = AsyncData(cargando);
    try {
      final traidos = await ref
          .read(cuentaRepositorioProvider)
          .pagos(
            distribuidorId: actual.distribuidorId,
            clienteId: actual.clienteId,
            desde: actual.pagos.length,
          );
      // Si mientras tanto se cambió de identidad o se refrescó la lista,
      // esta página ya no corresponde.
      if (!_sigueSiendo(cargando)) return true;
      final ids = {for (final p in actual.pagos) p.pago.id};
      state = AsyncData(
        actual.copyWith(
          pagos: [
            ...actual.pagos,
            for (final p in traidos)
              if (ids.add(p.pago.id)) p,
          ],
          hayMas: traidos.length >= tamanoPaginaPagos,
          cargandoMas: false,
        ),
      );
      return true;
    } catch (_) {
      if (_sigueSiendo(cargando)) {
        state = AsyncData(actual.copyWith(cargandoMas: false));
      }
      return false;
    } finally {
      _enCurso = false;
    }
  }

  /// La lista sigue siendo la que empezó a cargar: ni se está refrescando,
  /// ni un refresco falló (ese error no se borra con una página vieja).
  bool _sigueSiendo(PaginaPagos cargando) =>
      ref.mounted &&
      !state.isLoading &&
      !state.hasError &&
      identical(state.value, cargando);
}

/// Los pagos como los lee la pantalla: la [lectura] de [listaPagosProvider]
/// y la [pagina], solo si es de la bodega activa. Mientras llega la de otra,
/// [pagina] es `null`: nunca muestra pagos de otro distribuidor.
({AsyncValue<PaginaPagos> lectura, PaginaPagos? pagina}) observarPagos(
  WidgetRef ref,
) {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  final lectura = ref.watch(listaPagosProvider);
  return (
    lectura: lectura,
    pagina: lectura.valorVigente(
      (p) => p.distribuidorId == distribuidorId && p.clienteId == clienteId,
    ),
  );
}

/// Los pagos del pedido [pedidoId] del distribuidor activo, del más antiguo
/// al más reciente (los anulados incluidos). Se vuelve a leer al cambiar de
/// distribuidor. Sin un distribuidor activo falla con [StateError]. Sin
/// reintentos automáticos.
///
/// Las pantallas solo muestran los pagos de la bodega activa (ver
/// [Pago.distribuidorId] y [Pago.clienteId]): al cambiar de membresía,
/// Riverpod conserva los anteriores mientras llegan los nuevos.
@Riverpod(retry: sinReintentos)
Future<List<Pago>> pagosDePedido(Ref ref, String pedidoId) async {
  final distribuidorId = ref.watch(
    membresiaActivaProvider.select((m) => m?.distribuidorId),
  );
  if (distribuidorId == null) {
    throw StateError('No hay un distribuidor activo para leer los pagos.');
  }
  return ref
      .watch(cuentaRepositorioProvider)
      .pagosDePedido(distribuidorId: distribuidorId, pedidoId: pedidoId);
}
