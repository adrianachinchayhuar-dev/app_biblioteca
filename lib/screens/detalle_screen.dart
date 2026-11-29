import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/libro_database.dart';
import '../models/libro.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes.dart';
import '../widgets/portada_libro.dart';
import 'navegacion.dart';

/// Detalle de un libro: portada con Hero, datos, progreso, reseña y acciones.
class DetalleScreen extends StatefulWidget {
  final Libro libro;
  final String heroTag;
  const DetalleScreen({super.key, required this.libro, required this.heroTag});

  @override
  State<DetalleScreen> createState() => _DetalleScreenState();
}

class _DetalleScreenState extends State<DetalleScreen> {
  late Libro _libro = widget.libro;
  double? _arrastre; // valor del slider mientras se mueve

  @override
  void initState() {
    super.initState();
    // Se refresca cuando el libro cambia en la BD (p. ej. al volver de editar).
    LibroDatabase.instance.cambios.addListener(_recargar);
  }

  @override
  void dispose() {
    LibroDatabase.instance.cambios.removeListener(_recargar);
    super.dispose();
  }

  Future<void> _recargar() async {
    final actualizado = await LibroDatabase.instance.read(_libro.id!);
    if (!mounted) return;
    if (actualizado != null) setState(() => _libro = actualizado);
  }

  void _msg(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _favorito() async {
    await LibroDatabase.instance.cambiarFavorito(_libro.id!, !_libro.favorito);
  }

  Future<void> _editar() async {
    // El formulario recibe una copia fresca; al volver, la BD ya notificó
    // el cambio y _recargar actualiza esta pantalla (con comprobación mounted).
    await abrirFormulario(context, libro: _libro);
    if (!mounted) return;
    await _recargar();
  }

  Future<void> _eliminar() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar libro'),
        content: Text('¿Seguro que quieres eliminar "${_libro.titulo}"? '
            'Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB5524B)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await NotificationService.instance.cancelar(_libro.id!);
      await LibroDatabase.instance.delete(_libro.id!);
      if (mounted) navigator.pop();
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('No se pudo eliminar el libro')));
    }
  }

  Future<void> _programar() async {
    final fecha = await elegirFechaHora(context, inicial: _libro.fechaRecordatorio);
    if (fecha == null || !mounted) return;
    final ok = await programarRecordatorio(_libro, fecha);
    if (!mounted) return;
    _msg(ok
        ? 'Recordatorio programado 📖'
        : 'Guardado, pero la notificación no pudo programarse (revisa los permisos)');
  }

  Future<void> _quitarRecordatorio() async {
    await NotificationService.instance.cancelar(_libro.id!);
    await LibroDatabase.instance.guardarRecordatorio(_libro.id!, null);
    if (mounted) _msg('Recordatorio eliminado');
  }

  Future<void> _guardarProgreso(double v) async {
    final pagina = v.round();
    var nuevo = _libro.copyWith(paginaActual: pagina);
    if (pagina >= _libro.paginasTotal) {
      nuevo = nuevo.copyWith(estado: EstadoLibro.leido);
    } else if (_libro.estado == EstadoLibro.quieroLeer && pagina > 0) {
      nuevo = nuevo.copyWith(estado: EstadoLibro.leyendo);
    }
    await LibroDatabase.instance.update(nuevo);
    if (mounted) setState(() => _arrastre = null);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = _libro;
    final suave = cs.onSurface.withValues(alpha: 0.6);
    final puedeProgreso = l.paginasTotal > 0;
    final pagina = _arrastre ?? l.paginaActual.toDouble();
    final progreso = puedeProgreso ? (pagina / l.paginasTotal).clamp(0.0, 1.0) : l.progreso;
    final fechaFmt = DateFormat("EEEE d 'de' MMMM, HH:mm", 'es');

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Row(children: [
              _BotonCircular(
                  icono: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
              const Spacer(),
              _BotonCircular(
                icono: l.favorito ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: l.favorito ? const Color(0xFFC0615A) : null,
                onTap: _favorito,
              ),
              const SizedBox(width: 10),
              _BotonCircular(icono: Icons.edit_outlined, onTap: _editar),
            ]),
            const SizedBox(height: 18),
            Center(
              child: Container(
                width: 190,
                height: 280,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 34,
                        offset: const Offset(0, 18)),
                  ],
                ),
                child: PortadaLibro(
                  url: l.portadaUrl,
                  titulo: l.titulo,
                  autor: l.autor,
                  radio: 26,
                  heroTag: widget.heroTag,
                ),
              ),
            ),
            const SizedBox(height: 26),
            Text(l.titulo, textAlign: TextAlign.center, style: tt.headlineSmall),
            const SizedBox(height: 6),
            Text(l.autor,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: suave)),
            const SizedBox(height: 14),
            Center(child: Estrellas(valor: l.calificacion, size: 26)),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                EstadoBadge(estado: l.estado),
                _Dato(icono: Icons.sell_outlined, texto: l.genero),
                if (l.anioPublicacion > 0)
                  _Dato(icono: Icons.event_outlined, texto: '${l.anioPublicacion}'),
                if (l.paginasTotal > 0)
                  _Dato(icono: Icons.layers_outlined, texto: '${l.paginasTotal} págs.'),
              ],
            ),
            const SizedBox(height: 24),
            TarjetaSuave(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text('Progreso de lectura',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleMedium),
                  ),
                  Text('${(progreso * 100).round()}%',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: cs.primary, fontSize: 16)),
                ]),
                const SizedBox(height: 12),
                BarraProgreso(valor: progreso, alto: 10),
                const SizedBox(height: 10),
                Text(
                  puedeProgreso
                      ? 'Página ${pagina.round()} de ${l.paginasTotal}'
                      : 'Sin número de páginas registrado',
                  style: TextStyle(color: suave, fontSize: 13),
                ),
                if (puedeProgreso)
                  Slider(
                    value: pagina.clamp(0, l.paginasTotal.toDouble()),
                    min: 0,
                    max: l.paginasTotal.toDouble(),
                    onChanged: (v) => setState(() => _arrastre = v),
                    onChangeEnd: _guardarProgreso,
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            TarjetaSuave(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Reseña', style: tt.titleMedium),
                const SizedBox(height: 8),
                Text(
                  l.resena.trim().isEmpty ? 'Aún no escribiste una reseña.' : l.resena,
                  style: TextStyle(height: 1.5, color: l.resena.trim().isEmpty ? suave : null),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            TarjetaSuave(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.notifications_active_outlined, color: cs.primary),
                  const SizedBox(width: 10),
                  Text('Recordatorio', style: tt.titleMedium),
                ]),
                const SizedBox(height: 10),
                Text(
                  l.fechaRecordatorio == null
                      ? 'No hay ningún recordatorio para este libro.'
                      : toBeginningOfSentenceCase(fechaFmt.format(l.fechaRecordatorio!)),
                  style: TextStyle(color: suave),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _programar,
                      icon: const Icon(Icons.alarm_add_rounded, size: 20),
                      label: Text(l.fechaRecordatorio == null ? 'Leer este libro' : 'Reprogramar'),
                    ),
                  ),
                  if (l.fechaRecordatorio != null) ...[
                    const SizedBox(width: 10),
                    IconButton.outlined(
                      onPressed: _quitarRecordatorio,
                      icon: const Icon(Icons.notifications_off_outlined),
                      tooltip: 'Quitar recordatorio',
                    ),
                  ],
                ]),
              ]),
            ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: _eliminar,
              style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB5524B),
                  side: const BorderSide(color: Color(0x55B5524B))),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Eliminar libro'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BotonCircular extends StatelessWidget {
  final IconData icono;
  final VoidCallback onTap;
  final Color? color;
  const _BotonCircular({required this.icono, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        shape: BoxShape.circle,
        boxShadow: AppTheme.sombra(context),
      ),
      child: IconButton(onPressed: onTap, icon: Icon(icono, color: color)),
    );
  }
}

class _Dato extends StatelessWidget {
  final IconData icono;
  final String texto;
  const _Dato({required this.icono, required this.texto});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icono, size: 14, color: cs.onSurface.withValues(alpha: 0.6)),
        const SizedBox(width: 5),
        Text(texto, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}
