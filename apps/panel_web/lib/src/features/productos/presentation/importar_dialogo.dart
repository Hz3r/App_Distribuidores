import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/etiqueta.dart';
import '../domain/importar_productos.dart';
import 'catalogo_providers.dart';

enum _Paso { inicio, vista, importando, listo }

/// Importa productos desde un Excel: plantilla, vista previa con errores
/// por fila, avance y resumen. Solo para el admin.
class ImportarDialogo extends ConsumerStatefulWidget {
  const ImportarDialogo({super.key});

  /// Abre la ventana. Devuelve `true` si se guardó algo.
  static Future<bool?> mostrar(BuildContext context) => showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const ImportarDialogo(),
  );

  @override
  ConsumerState<ImportarDialogo> createState() => _ImportarDialogoState();
}

class _ImportarDialogoState extends ConsumerState<ImportarDialogo> {
  _Paso _paso = _Paso.inicio;
  PlanImportacion? _plan;
  ResultadoImportacion? _resultado;
  (int, int) _avance = (0, 0);
  bool _leyendo = false;
  String? _error;
  String? _aviso;

  Future<void> _descargarPlantilla() async {
    setState(() {
      _error = null;
      _aviso = null;
    });
    try {
      await ref.read(archivosImportacionProvider).descargarPlantilla();
      if (mounted) {
        setState(() => _aviso = 'Se descargó plantilla_productos.xlsx.');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'No pudimos descargar la plantilla. Inténtalo de '
              'nuevo.',
        );
      }
    }
  }

  Future<void> _elegir() async {
    setState(() {
      _leyendo = true;
      _error = null;
      _aviso = null;
    });
    try {
      final filas = await ref.read(archivosImportacionProvider).elegirExcel();
      if (filas == null || !mounted) {
        if (mounted) setState(() => _leyendo = false);
        return;
      }
      final productos = await ref.read(productosProvider.future);
      final categorias = await ref.read(categoriasProvider.future);
      final plan = planificarImportacion(
        filas,
        existentes: productos,
        categorias: categorias,
      );
      if (!mounted) return;
      setState(() {
        _leyendo = false;
        if (plan.errorGeneral case final motivo?) {
          _error = motivo;
          _paso = _Paso.inicio;
        } else {
          _plan = plan;
          _paso = _Paso.vista;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _leyendo = false;
          _paso = _Paso.inicio;
          _error =
              'No pudimos leer el archivo. Revisa que sea un Excel (.xlsx); '
              'si es .xls o .csv, ábrelo en Excel y guárdalo como .xlsx.';
        });
      }
    }
  }

  Future<void> _importar() async {
    final plan = _plan!;
    setState(() {
      _paso = _Paso.importando;
      _avance = (0, plan.aGuardar.length);
    });
    try {
      final resultado = await ref
          .read(accionesCatalogoProvider)
          .importar(
            plan,
            alAvanzar: (hechos, total) {
              if (mounted) setState(() => _avance = (hechos, total));
            },
          );
      if (mounted) {
        setState(() {
          _resultado = resultado;
          _paso = _Paso.listo;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _paso = _Paso.vista;
          _error = mensajeDe(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final error = _error;
    final aviso = _aviso;

    final (Widget contenido, List<Widget> botones) = switch (_paso) {
      _Paso.inicio => (
        _Inicio(leyendo: _leyendo),
        [
          TextButton(
            onPressed: _leyendo ? null : () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          OutlinedButton.icon(
            onPressed: _leyendo ? null : _descargarPlantilla,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Descargar plantilla'),
          ),
          FilledButton.icon(
            onPressed: _leyendo ? null : _elegir,
            icon: const Icon(Icons.upload_file_rounded, size: 18),
            label: const Text('Elegir archivo Excel'),
          ),
        ],
      ),
      _Paso.vista => (
        _Vista(plan: _plan!),
        [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          OutlinedButton(
            onPressed: _leyendo ? null : _elegir,
            child: const Text('Elegir otro archivo'),
          ),
          FilledButton(
            onPressed: _plan!.aGuardar.isEmpty ? null : _importar,
            child: Text(
              _plan!.aGuardar.length == 1
                  ? 'Importar 1 producto'
                  : 'Importar ${_plan!.aGuardar.length} productos',
            ),
          ),
        ],
      ),
      _Paso.importando => (
        _Avance(hechos: _avance.$1, total: _avance.$2),
        const <Widget>[],
      ),
      _Paso.listo => (
        _Resumen(resultado: _resultado!, plan: _plan!),
        [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Listo'),
          ),
        ],
      ),
    };

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Importar productos desde Excel',
                style: tema.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(child: contenido),
              if (aviso != null) ...[
                const SizedBox(height: 12),
                Text(
                  aviso,
                  style: const TextStyle(color: ColoresPanel.exito500),
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: 12),
                CajaError(error),
              ],
              if (botones.isNotEmpty) ...[
                const SizedBox(height: 20),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 8,
                  overflowSpacing: 8,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: botones,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Inicio extends StatelessWidget {
  const _Inicio({required this.leyendo});

  final bool leyendo;

  @override
  Widget build(BuildContext context) {
    const estilo = TextStyle(color: ColoresPanel.neutro700, height: 1.4);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Carga muchos productos de una vez, o actualiza sus precios.',
            style: estilo,
          ),
          const SizedBox(height: 12),
          for (final paso in const [
            '1. Descarga la plantilla y llénala: una fila por presentación.',
            '2. Elige el archivo. Antes de guardar verás qué se crea, qué se '
                'actualiza y qué filas tienen errores.',
            '3. Si un producto ya existe (mismo SKU o nombre), se actualizan '
                'sus precios y se agregan sus presentaciones nuevas. Su '
                'disponibilidad no cambia.',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(paso, style: estilo),
            ),
          if (leyendo) ...[
            const SizedBox(height: 16),
            const Row(
              children: [
                SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 10),
                Text('Leyendo el archivo…'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista({required this.plan});

  final PlanImportacion plan;

  @override
  Widget build(BuildContext context) {
    final errores = plan.errores;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (plan.nuevos > 0)
              Etiqueta(
                plan.nuevos == 1 ? '1 nuevo' : '${plan.nuevos} nuevos',
                tono: TonoEtiqueta.exito,
              ),
            if (plan.actualizados > 0)
              Etiqueta(
                plan.actualizados == 1
                    ? '1 se actualiza'
                    : '${plan.actualizados} se actualizan',
                tono: TonoEtiqueta.info,
              ),
            if (plan.sinCambios > 0)
              Etiqueta(
                plan.sinCambios == 1
                    ? '1 sin cambios'
                    : '${plan.sinCambios} sin cambios',
                tono: TonoEtiqueta.neutro,
              ),
            if (errores.isNotEmpty)
              Etiqueta(
                errores.length == 1
                    ? '1 fila con errores'
                    : '${errores.length} filas con errores',
                tono: TonoEtiqueta.peligro,
              ),
          ],
        ),
        if (plan.categoriasNuevas.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            plan.categoriasNuevas.length == 1
                ? 'Se creará la categoría ${plan.categoriasNuevas.single}.'
                : 'Se crearán ${plan.categoriasNuevas.length} categorías: '
                      '${plan.categoriasNuevas.join(', ')}.',
            style: const TextStyle(color: ColoresPanel.neutro700),
          ),
        ],
        const SizedBox(height: 12),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              if (errores.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ColoresPanel.peligro100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estos productos no se importarán hasta corregirlos:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: ColoresPanel.peligro500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final e in errores.take(12))
                        Text(
                          e.toString(),
                          style: const TextStyle(
                            fontSize: 13,
                            color: ColoresPanel.neutro900,
                          ),
                        ),
                      if (errores.length > 12)
                        Text(
                          'y ${errores.length - 12} más.',
                          style: const TextStyle(fontSize: 13),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              for (final producto in plan.productos)
                _FilaProducto(producto: producto),
              if (plan.productos.isEmpty && errores.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'El archivo no tiene productos. Llena la hoja Productos de '
                    'la plantilla.',
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilaProducto extends StatelessWidget {
  const _FilaProducto({required this.producto});

  final ProductoAImportar producto;

  @override
  Widget build(BuildContext context) {
    final (texto, tono) = switch (producto.accion) {
      AccionImportacion.nuevo => ('Nuevo', TonoEtiqueta.exito),
      AccionImportacion.actualiza => ('Se actualiza', TonoEtiqueta.info),
      AccionImportacion.sinCambios => ('Sin cambios', TonoEtiqueta.neutro),
    };
    final detalle = [
      for (final p in producto.presentaciones)
        switch (p.existente) {
          final anterior? when p.cambia =>
            '${p.nombre} ${anterior.precioBaseCentimos.formatoSoles} → '
                '${p.precioCentimos.formatoSoles}',
          _? => '${p.nombre} ${p.precioCentimos.formatoSoles}',
          null =>
            '${p.nombre} ${p.precioCentimos.formatoSoles}'
                '${producto.existente == null ? '' : ' (nueva)'}',
        },
      if (producto.disponible > 0)
        cantidadConUnidad(producto.disponible, producto.unidad),
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: ColoresPanel.neutro200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  producto.nombre,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: ColoresPanel.neutro900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detalle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ColoresPanel.neutro500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Etiqueta(texto, tono: tono),
        ],
      ),
    );
  }
}

class _Avance extends StatelessWidget {
  const _Avance({required this.hechos, required this.total});

  final int hechos;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        LinearProgressIndicator(
          value: total == 0 ? null : hechos / total,
          minHeight: 8,
          borderRadius: BorderRadius.circular(999),
          semanticsLabel: 'Importando productos',
          semanticsValue: '$hechos de $total',
        ),
        const SizedBox(height: 12),
        Text(
          'Guardando $hechos de $total… No cierres esta ventana.',
          style: const TextStyle(color: ColoresPanel.neutro700),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.resultado, required this.plan});

  final ResultadoImportacion resultado;
  final PlanImportacion plan;

  @override
  Widget build(BuildContext context) {
    final partes = [
      if (resultado.creados > 0)
        resultado.creados == 1
            ? '1 producto creado'
            : '${resultado.creados} productos creados',
      if (resultado.actualizados > 0)
        resultado.actualizados == 1
            ? '1 actualizado'
            : '${resultado.actualizados} actualizados',
    ];
    final filasConError = plan.errores.length;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                resultado.fallidos.isEmpty
                    ? Icons.check_circle_rounded
                    : Icons.warning_amber_rounded,
                color: resultado.fallidos.isEmpty
                    ? ColoresPanel.exito500
                    : ColoresPanel.aviso500,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  partes.isEmpty
                      ? 'No se guardó ningún producto.'
                      : 'Listo: ${partes.join(', ')}.',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: ColoresPanel.neutro900,
                  ),
                ),
              ),
            ],
          ),
          if (filasConError > 0) ...[
            const SizedBox(height: 8),
            Text(
              filasConError == 1
                  ? '1 fila con errores no se importó.'
                  : '$filasConError filas con errores no se importaron.',
              style: const TextStyle(color: ColoresPanel.neutro700),
            ),
          ],
          if (resultado.fallidos.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'No se pudieron guardar:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            for (final (nombre, motivo) in resultado.fallidos)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('$nombre: $motivo'),
              ),
          ],
        ],
      ),
    );
  }
}
