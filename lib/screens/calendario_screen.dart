import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../database/libro_database.dart';
import '../models/libro.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes.dart';
import '../widgets/portada_libro.dart';
import 'navegacion.dart';

/// Calendario con los recordatorios de lectura programados.
class CalendarioScreen extends StatefulWidget {
  const CalendarioScreen({super.key});

  @override
  State<CalendarioScreen> createState() => _CalendarioScreenState();
}

class _CalendarioScreenState extends State<CalendarioScreen> {
  final _db = LibroDatabase.instance;

  Map<DateTime, List<Libro>> _eventos = {};
  DateTime _enfocado = DateTime.now();
  DateTime _seleccionado = DateTime.now();
  CalendarFormat _formato = CalendarFormat.month;

  DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    _cargar();
    _db.cambios.addListener(_cargar);
  }

  @override
  void dispose() {
    _db.cambios.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    final libros = await _db.conRecordatorio();
    final mapa = <DateTime, List<Libro>>{};
    for (final l in libros) {
      mapa.putIfAbsent(_dia(l.fechaRecordatorio!), () => []).add(l);
    }
    if (!mounted) return;
    setState(() => _eventos = mapa);
  }

  List<Libro> _delDia(DateTime d) => _eventos[_dia(d)] ?? [];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final suave = cs.onSurface.withValues(alpha: 0.6);
    final lista = _delDia(_seleccionado);
    final titulo = toBeginningOfSentenceCase(
        DateFormat("EEEE d 'de' MMMM", 'es').format(_seleccionado));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
        children: [
          Text('Calendario', style: tt.headlineMedium),
          const SizedBox(height: 4),
          Text('Tus momentos de lectura', style: TextStyle(color: suave)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(28),
              boxShadow: AppTheme.sombra(context),
            ),
            child: TableCalendar<Libro>(
              locale: 'es',
              firstDay: DateTime(2020),
              lastDay: DateTime(2035),
              focusedDay: _enfocado,
              calendarFormat: _formato,
              startingDayOfWeek: StartingDayOfWeek.monday,
              availableCalendarFormats: const {
                CalendarFormat.month: 'Mes',
                CalendarFormat.twoWeeks: '2 sem.',
                CalendarFormat.week: 'Semana',
              },
              selectedDayPredicate: (d) => isSameDay(d, _seleccionado),
              eventLoader: _delDia,
              onDaySelected: (sel, foc) => setState(() {
                _seleccionado = sel;
                _enfocado = foc;
              }),
              onPageChanged: (f) => _enfocado = f,
              onFormatChanged: (f) => setState(() => _formato = f),
              headerStyle: HeaderStyle(
                titleCentered: true,
                formatButtonDecoration: BoxDecoration(
                  border: Border.all(color: cs.onSurface.withValues(alpha: 0.2)),
                  borderRadius: BorderRadius.circular(20),
                ),
                formatButtonTextStyle: const TextStyle(fontSize: 12),
                titleTextStyle: tt.titleMedium!,
                leftChevronIcon: const Icon(Icons.chevron_left_rounded),
                rightChevronIcon: const Icon(Icons.chevron_right_rounded),
              ),
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: TextStyle(fontSize: 12, color: suave),
                weekendStyle: TextStyle(fontSize: 12, color: suave),
              ),
              calendarStyle: CalendarStyle(
                outsideDaysVisible: false,
                todayDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.dorado, width: 1.6),
                ),
                todayTextStyle: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w700),
                selectedDecoration:
                    BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                selectedTextStyle:
                    TextStyle(color: cs.onPrimary, fontWeight: FontWeight.w700),
                markerDecoration:
                    const BoxDecoration(color: AppColors.dorado, shape: BoxShape.circle),
                markerSize: 6,
                markersMaxCount: 3,
                markerMargin: const EdgeInsets.symmetric(horizontal: 1),
              ),
            ),
          ),
          const SizedBox(height: 26),
          Text(titulo, style: tt.titleLarge),
          const SizedBox(height: 14),
          if (lista.isEmpty)
            TarjetaSuave(
              child: Row(children: [
                Icon(Icons.event_available_outlined, color: cs.secondary),
                const SizedBox(width: 14),
                Expanded(
                  child: Text('No hay lecturas programadas para este día.',
                      style: TextStyle(color: suave)),
                ),
              ]),
            )
          else
            for (final l in lista) ...[
              TarjetaSuave(
                padding: const EdgeInsets.all(12),
                onTap: () => abrirDetalle(context, l, 'cal_${l.id}'),
                child: Row(children: [
                  SizedBox(
                    width: 52,
                    height: 76,
                    child: PortadaLibro(
                        url: l.portadaUrl,
                        titulo: l.titulo,
                        autor: l.autor,
                        radio: 12,
                        heroTag: 'cal_${l.id}'),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.titleMedium),
                      const SizedBox(height: 3),
                      Text(l.autor, style: TextStyle(fontSize: 12.5, color: suave)),
                    ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.dorado.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.alarm_rounded, size: 15, color: AppColors.dorado),
                      const SizedBox(width: 5),
                      Text(DateFormat('HH:mm').format(l.fechaRecordatorio!),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}
