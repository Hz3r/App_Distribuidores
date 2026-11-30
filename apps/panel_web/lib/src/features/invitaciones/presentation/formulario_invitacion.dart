import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/estados.dart';
import '../../clientes/domain/clientes_repositorio.dart';
import '../../clientes/presentation/clientes_providers.dart';

/// Días de vigencia que se pueden elegir para un código.
const vigenciasInvitacion = [3, 7, 15, 30];

/// Formulario para generar un código: para un cliente ya registrado o para
/// uno nuevo (se registra con su nombre y celular, y luego se invita).
///
/// Va fijo en la página en pantallas anchas y dentro de una ventana en las
/// demás.
class FormularioInvitacion extends ConsumerStatefulWidget {
  const FormularioInvitacion({
    required this.clientes,
    required this.alGenerar,
    this.alCancelar,
    super.key,
  });

  /// Clientes entre los que se puede elegir (los activos).
  final List<ClienteNegocio> clientes;

  /// Se generó el código de [negocio].
  final void Function(Invitacion invitacion, String negocio) alGenerar;

  /// Si viene, hay un botón Cancelar (cuando va dentro de una ventana).
  final VoidCallback? alCancelar;

  @override
  ConsumerState<FormularioInvitacion> createState() =>
      _FormularioInvitacionState();
}

class _FormularioInvitacionState extends ConsumerState<FormularioInvitacion> {
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _celular = TextEditingController();

  /// Invitar a alguien que todavía no está en Clientes.
  late bool _nuevo = widget.clientes.isEmpty;
  String? _clienteId;

  /// Cliente recién registrado aquí; puede no estar aún en
  /// `widget.clientes`.
  ({String id, String nombre})? _creado;
  int _dias = 7;
  bool _generando = false;
  String? _error;

  /// Cambia para vaciar los campos tras generar.
  int _version = 0;

  @override
  void dispose() {
    _nombre.dispose();
    _celular.dispose();
    super.dispose();
  }

  Future<void> _generar() async {
    if (_generando) return;
    if (!(_formulario.currentState?.validate() ?? false)) return;
    setState(() {
      _generando = true;
      _error = null;
    });
    final acciones = ref.read(accionesClientesProvider);
    try {
      var id = _clienteId;
      if (_nuevo) {
        final nombre = _nombre.text.trim();
        final celular = _celular.text.trim();
        id = await acciones.crearCliente(
          DatosCliente(
            nombreNegocio: nombre,
            telefono: celular.isEmpty ? null : celular,
          ),
        );
        if (!mounted) return;
        // Ya está registrado: si el código fallara, queda elegido para
        // reintentar sin registrarlo dos veces.
        setState(() {
          _creado = (id: id!, nombre: nombre);
          _clienteId = id;
          _nuevo = false;
          _version++;
        });
      }
      final invitacion = await acciones.invitar(id!, diasVigencia: _dias);
      if (!mounted) return;
      final negocio =
          widget.clientes
              .where((c) => c.id == id)
              .map((c) => c.nombreNegocio)
              .firstOrNull ??
          _creado?.nombre ??
          'tu cliente';
      setState(() {
        _generando = false;
        _clienteId = null;
        _creado = null;
        _nuevo = widget.clientes.isEmpty;
        _nombre.clear();
        _celular.clear();
        _version++;
      });
      widget.alGenerar(invitacion, negocio);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _generando = false;
        _error = mensajeDeClientes(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final creado = _creado;
    final alCancelar = widget.alCancelar;
    final opciones = [
      for (final c in widget.clientes) (id: c.id, nombre: c.nombreNegocio),
      if (creado != null && !widget.clientes.any((c) => c.id == creado.id))
        creado,
    ];

    return Form(
      key: _formulario,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (opciones.isNotEmpty) ...[
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Ya registrado')),
                ButtonSegment(value: true, label: Text('Cliente nuevo')),
              ],
              selected: {_nuevo},
              onSelectionChanged: _generando
                  ? null
                  : (valor) => setState(() {
                      _nuevo = valor.single;
                      _error = null;
                    }),
            ),
            const SizedBox(height: 14),
          ],
          if (!_nuevo)
            DropdownButtonFormField<String>(
              key: ValueKey('cliente-$_version'),
              initialValue: _clienteId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Cliente'),
              items: [
                for (final opcion in opciones)
                  DropdownMenuItem(
                    value: opcion.id,
                    child: Text(opcion.nombre, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _generando
                  ? null
                  : (v) => setState(() => _clienteId = v),
              validator: (v) => v == null ? 'Elige un cliente.' : null,
            )
          else ...[
            TextFormField(
              controller: _nombre,
              enabled: !_generando,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre del negocio',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Escribe el nombre del negocio.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _celular,
              enabled: !_generando,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Celular del encargado (opcional)',
                helperText:
                    'Se registra en Clientes; luego completas el resto.',
                helperMaxLines: 2,
              ),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            key: ValueKey('dias-$_version'),
            initialValue: _dias,
            decoration: const InputDecoration(labelText: 'El código vence en'),
            items: [
              for (final dias in vigenciasInvitacion)
                DropdownMenuItem(value: dias, child: Text('$dias días')),
            ],
            onChanged: _generando
                ? null
                : (v) => setState(() => _dias = v ?? _dias),
          ),
          if (error != null) ...[const SizedBox(height: 12), CajaError(error)],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _generando ? null : _generar,
            icon: _generando
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.key_outlined, size: 18),
            label: const Text('Generar código'),
          ),
          if (alCancelar != null) ...[
            const SizedBox(height: 4),
            TextButton(
              onPressed: _generando ? null : alCancelar,
              child: const Text('Cancelar'),
            ),
          ],
        ],
      ),
    );
  }
}
