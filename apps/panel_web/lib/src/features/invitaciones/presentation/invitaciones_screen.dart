import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/etiqueta.dart';
import '../../../shared/widgets/pagina_panel.dart';
import '../../../shared/widgets/pastillas_filtro.dart';
import '../../../shared/widgets/tabla_panel.dart';
import '../../../shared/widgets/tarjeta_seccion.dart';
import '../../clientes/domain/acceso_cliente.dart';
import '../../clientes/presentation/clientes_providers.dart';
import '../../clientes/presentation/invitar_dialogo.dart';
import '../../sesion/presentation/control_acceso.dart';
import 'formulario_invitacion.dart';

/// Códigos con los que los clientes entran a la app: se generan aquí y se
/// ve cuáles siguen vigentes, cuáles ya se usaron y cuáles vencieron.
///
/// En pantallas anchas el formulario va fijo a la izquierda y la tabla a la
/// derecha. En las demás, el formulario se abre con un botón y la lista usa
/// todo el ancho (tarjetas en celular). La página se desplaza entera.
class InvitacionesScreen extends ConsumerStatefulWidget {
  const InvitacionesScreen({super.key});

  /// Desde este ancho de contenido, formulario y tabla van lado a lado.
  static const anchoDosColumnas = 1080.0;

  /// Desde este ancho de contenido la lista es una tabla.
  static const anchoTabla = 700.0;

  @override
  ConsumerState<InvitacionesScreen> createState() => _InvitacionesScreenState();
}

class _InvitacionesScreenState extends ConsumerState<InvitacionesScreen> {
  /// Null = todas.
  EstadoInvitacion? _estado;

  /// El último código generado en esta visita, para tenerlo a la mano.
  ({Invitacion invitacion, String negocio})? _generada;

  /// Invitaciones que se están renovando.
  final _renovando = <String>{};

  String get _distribuidor =>
      ref.read(membresiaActivaProvider)?.distribuidor?.nombreVisible ??
      'tu distribuidor';

  void _alGenerar(Invitacion invitacion, String negocio) =>
      setState(() => _generada = (invitacion: invitacion, negocio: negocio));

  /// En pantallas angostas el formulario va en una ventana.
  Future<void> _abrirFormulario(List<ClienteNegocio> activos) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (contexto) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Nueva invitación',
                  style: Theme.of(contexto).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                FormularioInvitacion(
                  clientes: activos,
                  alCancelar: () => Navigator.of(contexto).pop(),
                  alGenerar: (invitacion, negocio) {
                    Navigator.of(contexto).pop();
                    _alGenerar(invitacion, negocio);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _copiar(String texto, String aviso) async {
    final avisos = ScaffoldMessenger.maybeOf(context);
    await Clipboard.setData(ClipboardData(text: texto));
    avisos?.showSnackBar(SnackBar(content: Text(aviso)));
  }

  Future<void> _copiarMensaje(Invitacion invitacion) => _copiar(
    mensajeDeInvitacion(distribuidor: _distribuidor, invitacion: invitacion),
    'Mensaje copiado. Pégalo en WhatsApp.',
  );

  /// Genera otro código para el mismo cliente (el anterior venció o se
  /// anuló).
  Future<void> _renovar(Invitacion invitacion, String negocio) async {
    final clienteId = invitacion.clienteNegocioId;
    if (clienteId == null || !_renovando.add(invitacion.id)) return;
    setState(() {});
    final avisos = ScaffoldMessenger.maybeOf(context);
    try {
      final nueva = await ref
          .read(accionesClientesProvider)
          .invitar(clienteId, diasVigencia: 7);
      if (mounted) _alGenerar(nueva, negocio);
      avisos?.showSnackBar(
        SnackBar(content: Text('Código nuevo para $negocio: ${nueva.codigo}.')),
      );
    } catch (e) {
      avisos?.showSnackBar(SnackBar(content: Text(mensajeDeClientes(e))));
    } finally {
      _renovando.remove(invitacion.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _revocar(Invitacion invitacion, String negocio) async {
    final avisos = ScaffoldMessenger.maybeOf(context);
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Anular código'),
        content: Text(
          'El código ${invitacion.codigo} de $negocio dejará de servir. Esto '
          'no se puede deshacer; si hace falta, generas otro.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Conservar código'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ColoresPanel.peligro500,
            ),
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Anular código'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;
    try {
      await ref.read(accionesClientesProvider).revocar(invitacion);
      if (mounted && _generada?.invitacion.id == invitacion.id) {
        setState(() => _generada = null);
      }
      avisos?.showSnackBar(const SnackBar(content: Text('Código anulado.')));
    } catch (e) {
      avisos?.showSnackBar(SnackBar(content: Text(mensajeDeClientes(e))));
    }
  }

  void _verCliente(String clienteId) =>
      GoRouter.maybeOf(context)?.go('${AppRutas.clientes}/$clienteId');

  @override
  Widget build(BuildContext context) {
    final consulta = ref.watch(invitacionesProvider);
    final clientes =
        ref.watch(clientesProvider).value ?? const <ClienteNegocio>[];
    final ahora = ref.watch(relojProvider)();
    final invitaciones = consulta.value;
    final activos = [
      for (final c in clientes)
        if (c.activo) c,
    ];
    const descripcion =
        'Genera códigos para que tus clientes entren a la app y vean solo tu '
        'catálogo.';

    if (invitaciones == null) {
      return PaginaDeslizable(
        titulo: 'Invitaciones',
        descripcion: descripcion,
        contenido: (_, _) => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: consulta.hasError
                ? EstadoAviso.error(
                    alReintentar: () => ref.invalidate(invitacionesProvider),
                  )
                : const EstadoCarga(),
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, limites) {
        final dosColumnas =
            limites.maxWidth - margenDePagina(limites.maxWidth) * 2 >=
            InvitacionesScreen.anchoDosColumnas;
        return PaginaDeslizable(
          titulo: 'Invitaciones',
          descripcion: descripcion,
          acciones: [
            // Con dos columnas el formulario ya está a la vista.
            if (!dosColumnas)
              FilledButton.icon(
                onPressed: () => _abrirFormulario(activos),
                icon: const Icon(Icons.key_outlined, size: 18),
                label: const Text('Nueva invitación'),
              ),
          ],
          contenido: (context, ancho) => dosColumnas
              ? _enDosColumnas(invitaciones, clientes, activos, ahora, ancho)
              : _apilado(invitaciones, clientes, ahora, ancho),
        );
      },
    );
  }

  /// Formulario y código a la izquierda; aviso, filtros y tabla a la
  /// derecha.
  List<Widget> _enDosColumnas(
    List<Invitacion> invitaciones,
    List<ClienteNegocio> clientes,
    List<ClienteNegocio> activos,
    DateTime ahora,
    double ancho,
  ) {
    const anchoFormulario = 340.0;
    const hueco = 20.0;
    final generada = _generada;
    return [
      SliverCrossAxisGroup(
        slivers: [
          SliverConstrainedCrossAxis(
            maxExtent: anchoFormulario,
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TarjetaSeccion(
                    titulo: 'Nueva invitación',
                    margen: 20,
                    child: FormularioInvitacion(
                      clientes: activos,
                      alGenerar: _alGenerar,
                    ),
                  ),
                  if (generada != null) ...[
                    const SizedBox(height: 16),
                    _tarjetaCodigo(generada),
                  ],
                ],
              ),
            ),
          ),
          SliverCrossAxisExpanded(
            flex: 1,
            sliver: SliverPadding(
              padding: const EdgeInsets.only(left: hueco),
              sliver: SliverMainAxisGroup(
                slivers: _lista(
                  invitaciones,
                  clientes,
                  ahora,
                  ancho: ancho - anchoFormulario - hueco,
                  enTabla: true,
                  sinCodigos: const _SinCodigos(
                    mensaje:
                        'Usa el formulario: elige un cliente o registra uno '
                        'nuevo, y envíale su código.',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ];
  }

  /// Todo en una columna: el código recién generado, el aviso, los filtros
  /// y la lista.
  List<Widget> _apilado(
    List<Invitacion> invitaciones,
    List<ClienteNegocio> clientes,
    DateTime ahora,
    double ancho,
  ) {
    final generada = _generada;
    return [
      if (generada != null) ...[
        SliverToBoxAdapter(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _tarjetaCodigo(generada),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
      ..._lista(
        invitaciones,
        clientes,
        ahora,
        ancho: ancho,
        enTabla: ancho >= InvitacionesScreen.anchoTabla,
        sinCodigos: const _SinCodigos(
          mensaje:
              'Toca "Nueva invitación": elige un cliente o registra uno '
              'nuevo, y envíale su código.',
        ),
      ),
    ];
  }

  Widget _tarjetaCodigo(({Invitacion invitacion, String negocio}) generada) {
    final invitacion = generada.invitacion;
    return _CodigoGenerado(
      invitacion: invitacion,
      negocio: generada.negocio,
      alCopiar: () => _copiar(invitacion.codigo, 'Código copiado.'),
      alCopiarMensaje: () => _copiarMensaje(invitacion),
      alCerrar: () => setState(() => _generada = null),
    );
  }

  /// Aviso, filtros y los códigos (tabla o tarjetas), como *slivers*.
  List<Widget> _lista(
    List<Invitacion> invitaciones,
    List<ClienteNegocio> clientes,
    DateTime ahora, {
    required double ancho,
    required bool enTabla,
    required Widget sinCodigos,
  }) {
    final negocios = {for (final c in clientes) c.id: c};
    final estados = {for (final i in invitaciones) i.id: estadoDe(i, ahora)};
    final estado = _estado;
    final filtradas = [
      for (final i in invitaciones)
        if (estado == null || estados[i.id] == estado) i,
    ];

    _Fila filaDe(Invitacion invitacion) {
      final cliente = negocios[invitacion.clienteNegocioId];
      return _Fila(
        invitacion: invitacion,
        estado: estados[invitacion.id] ?? EstadoInvitacion.vencida,
        negocio: cliente?.nombreNegocio ?? 'Cliente',
        // Solo se renueva para un cliente que sigue activo.
        renovable: cliente?.activo ?? false,
      );
    }

    return [
      const SliverToBoxAdapter(child: _Aviso()),
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
      if (invitaciones.isEmpty)
        SliverToBoxAdapter(child: sinCodigos)
      else ...[
        SliverToBoxAdapter(
          child: PastillasFiltro(
            enUnaFila: ancho < InvitacionesScreen.anchoTabla,
            pastillas: [
              PastillaFiltro(
                texto: 'Todas (${invitaciones.length})',
                seleccionada: estado == null,
                alTocar: () => setState(() => _estado = null),
              ),
              for (final opcion in EstadoInvitacion.values)
                PastillaFiltro(
                  texto:
                      '${_plural(opcion)} '
                      '(${estados.values.where((e) => e == opcion).length})',
                  seleccionada: estado == opcion,
                  alTocar: () => setState(() => _estado = opcion),
                ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        if (filtradas.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: EstadoAviso(
                icono: Icons.filter_alt_off_outlined,
                titulo: 'No hay códigos en este estado',
                mensaje: 'Mira todos para ver el resto.',
                accion: OutlinedButton(
                  onPressed: () => setState(() => _estado = null),
                  child: const Text('Ver todas'),
                ),
              ),
            ),
          )
        else if (enTabla)
          _tabla(filtradas, filaDe, conCreado: ancho >= 860)
        else
          SliverList.separated(
            itemCount: filtradas.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, indice) {
              final fila = filaDe(filtradas[indice]);
              return _TarjetaInvitacion(
                fila: fila,
                accion: _accion(fila),
                menu: _menu(fila),
              );
            },
          ),
      ],
    ];
  }

  Widget _tabla(
    List<Invitacion> invitaciones,
    _Fila Function(Invitacion) filaDe, {
    required bool conCreado,
  }) {
    return SliverTablaPanel(
      columnas: [
        const ColumnaTabla('Código', ancho: 112),
        const ColumnaTabla('Cliente', flex: 3),
        if (conCreado) const ColumnaTabla('Creado', ancho: 96),
        const ColumnaTabla('Vence', ancho: 96),
        const ColumnaTabla('Estado', ancho: 88),
        const ColumnaTabla('', ancho: 168, aLaDerecha: true),
      ],
      cantidadFilas: invitaciones.length,
      celdasDeFila: (context, indice) {
        final fila = filaDe(invitaciones[indice]);
        final invitacion = fila.invitacion;
        final menu = _menu(fila);
        return [
          _Codigo(fila),
          Text(fila.negocio, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (conCreado) Text(fechaCorta(invitacion.creadoEn)),
          Text(fechaCorta(invitacion.venceEn)),
          Etiqueta(_singular(fila.estado), tono: _tono(fila.estado)),
          // Si no cabe (letra grande), se encoge en vez de salirse.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [?_accion(fila), ?menu],
            ),
          ),
        ];
      },
    );
  }

  /// La acción principal de un código, según en qué está.
  Widget? _accion(_Fila fila) {
    final invitacion = fila.invitacion;
    final clienteId = invitacion.clienteNegocioId;
    return switch (fila.estado) {
      EstadoInvitacion.vigente => TextButton(
        onPressed: () => _copiarMensaje(invitacion),
        child: const Text('Copiar mensaje'),
      ),
      EstadoInvitacion.usada when clienteId != null => TextButton(
        onPressed: () => _verCliente(clienteId),
        child: const Text('Ver cliente'),
      ),
      EstadoInvitacion.vencida ||
      EstadoInvitacion.revocada when fila.renovable => TextButton(
        onPressed: _renovando.contains(invitacion.id)
            ? null
            : () => _renovar(invitacion, fila.negocio),
        child: const Text('Renovar'),
      ),
      _ => null,
    };
  }

  /// Más acciones de un código vigente: copiar solo el código o anularlo.
  Widget? _menu(_Fila fila) {
    if (fila.estado != EstadoInvitacion.vigente) return null;
    final invitacion = fila.invitacion;
    return PopupMenuButton<String>(
      tooltip: 'Más acciones de ${invitacion.codigo}',
      icon: const Icon(Icons.more_vert_rounded, size: 20),
      onSelected: (accion) => switch (accion) {
        'copiar' => _copiar(invitacion.codigo, 'Código copiado.'),
        _ => _revocar(invitacion, fila.negocio),
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'copiar', child: Text('Copiar código')),
        PopupMenuItem(value: 'anular', child: Text('Anular código')),
      ],
    );
  }
}

/// Un código con lo que se sabe de él para pintarlo.
class _Fila {
  const _Fila({
    required this.invitacion,
    required this.estado,
    required this.negocio,
    required this.renovable,
  });

  final Invitacion invitacion;
  final EstadoInvitacion estado;
  final String negocio;
  final bool renovable;
}

String _singular(EstadoInvitacion estado) => switch (estado) {
  EstadoInvitacion.vigente => 'Vigente',
  EstadoInvitacion.usada => 'Usada',
  EstadoInvitacion.vencida => 'Vencida',
  EstadoInvitacion.revocada => 'Anulada',
};

String _plural(EstadoInvitacion estado) => switch (estado) {
  EstadoInvitacion.vigente => 'Vigentes',
  EstadoInvitacion.usada => 'Usadas',
  EstadoInvitacion.vencida => 'Vencidas',
  EstadoInvitacion.revocada => 'Anuladas',
};

TonoEtiqueta _tono(EstadoInvitacion estado) => switch (estado) {
  EstadoInvitacion.vigente => TonoEtiqueta.aviso,
  EstadoInvitacion.usada => TonoEtiqueta.exito,
  EstadoInvitacion.vencida => TonoEtiqueta.neutro,
  EstadoInvitacion.revocada => TonoEtiqueta.peligro,
};

class _Codigo extends StatelessWidget {
  const _Codigo(this.fila);

  final _Fila fila;

  @override
  Widget build(BuildContext context) {
    return Text(
      fila.invitacion.codigo,
      maxLines: 1,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        color: fila.estado == EstadoInvitacion.vigente
            ? ColoresPanel.primario500
            : ColoresPanel.neutro500,
      ),
    );
  }
}

/// Explica cómo funcionan los códigos.
class _Aviso extends StatelessWidget {
  const _Aviso();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ColoresPanel.primario50,
        border: Border.all(color: ColoresPanel.primario100),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.storefront_outlined,
            size: 20,
            color: ColoresPanel.primario700,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Cada código sirve una sola vez. Tu cliente lo escribe en la '
              'app al crear su cuenta y queda vinculado solo a tu negocio.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: ColoresPanel.primario900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SinCodigos extends StatelessWidget {
  const _SinCodigos({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: EstadoAviso(
        icono: Icons.key_outlined,
        titulo: 'Aún no generaste códigos',
        mensaje: mensaje,
      ),
    );
  }
}

/// El código recién generado, en grande, para copiarlo o enviarlo.
class _CodigoGenerado extends StatelessWidget {
  const _CodigoGenerado({
    required this.invitacion,
    required this.negocio,
    required this.alCopiar,
    required this.alCopiarMensaje,
    required this.alCerrar,
  });

  final Invitacion invitacion;
  final String negocio;
  final VoidCallback alCopiar;
  final VoidCallback alCopiarMensaje;
  final VoidCallback alCerrar;

  @override
  Widget build(BuildContext context) {
    final boton = OutlinedButton.styleFrom(
      foregroundColor: ColoresPanel.blanco,
      side: const BorderSide(color: ColoresPanel.primario700),
      backgroundColor: ColoresPanel.primario700,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );
    return Container(
      decoration: BoxDecoration(
        color: ColoresPanel.primario900,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'CÓDIGO GENERADO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                    color: ColoresPanel.acento500,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Ocultar el código generado',
                onPressed: alCerrar,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: ColoresPanel.primario100,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SelectableText(
                    invitacion.codigo,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 4,
                      color: ColoresPanel.blanco,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$negocio · vence el ${fechaCorta(invitacion.venceEn)}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: ColoresPanel.primario100,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      style: boton,
                      onPressed: alCopiar,
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copiar'),
                    ),
                    OutlinedButton.icon(
                      style: boton,
                      onPressed: alCopiarMensaje,
                      icon: const Icon(Icons.chat_outlined, size: 16),
                      label: const Text('Mensaje para WhatsApp'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Un código en celular: lo mismo que una fila de la tabla, en tarjeta.
class _TarjetaInvitacion extends StatelessWidget {
  const _TarjetaInvitacion({
    required this.fila,
    required this.accion,
    required this.menu,
  });

  final _Fila fila;
  final Widget? accion;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final invitacion = fila.invitacion;
    final accion = this.accion;
    final menu = this.menu;
    return Container(
      decoration: BoxDecoration(
        color: ColoresPanel.blanco,
        border: Border.all(color: ColoresPanel.neutro200),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(child: _Codigo(fila)),
                Etiqueta(_singular(fila.estado), tono: _tono(fila.estado)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            fila.negocio,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: ColoresPanel.neutro900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Creado ${fechaCorta(invitacion.creadoEn)} · '
            'vence ${fechaCorta(invitacion.venceEn)}',
            style: const TextStyle(fontSize: 12, color: ColoresPanel.neutro500),
          ),
          if (accion != null || menu != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [?accion, ?menu],
            )
          else
            const SizedBox(height: 6),
        ],
      ),
    );
  }
}
