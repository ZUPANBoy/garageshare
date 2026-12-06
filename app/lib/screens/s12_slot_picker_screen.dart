import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/booking_view_model.dart';
import '../widgets/states.dart';
import 's14_my_bookings_screen.dart';
import '../l10n/lang.dart';

/// S-12 Izbira termina: days, free and occupied slots (live), "Rezerviraj" (US-06, A2).
class SlotPickerScreen extends StatefulWidget {
  const SlotPickerScreen({super.key, required this.workshopId});
  final String workshopId;

  @override
  State<SlotPickerScreen> createState() => _SlotPickerScreenState();
}

class _SlotPickerScreenState extends State<SlotPickerScreen> {
  DateTime? _day;
  DateTime? _slot;

  @override
  void initState() {
    super.initState();
    context.read<BookingViewModel>().watchWorkshop(widget.workshopId);
  }

  Future<void> _book() async {
    final vm = context.read<BookingViewModel>();
    final w = vm.workshopById(widget.workshopId);
    if (w == null || _slot == null) return;
    final error = await vm.book(w, _slot!);
    if (!mounted) return;
    if (error != null) {
      setState(() => _slot = null);
      showSnack(context, error);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Rezervacija potrjena', 'Booking confirmed')),
        content: Text('${w.name}\n${DateFormat(tr('EEEE, d. M. yyyy, HH:mm', 'EEEE d MMM yyyy, HH:mm'), Lang.locale).format(_slot!)}'),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(tr('V redu', 'OK')))],
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MyBookingsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookingViewModel>();
    final w = vm.workshopById(widget.workshopId);
    if (w == null) {
      return Scaffold(appBar: AppBar(), body: ErrorView(message: tr('Delavnica ne obstaja', 'The workshop does not exist')));
    }
    final days = vm.openDays(w);
    final day = _day ?? (days.isEmpty ? null : days.first);
    final slots = day == null ? const <(DateTime, SlotState)>[] : vm.slots(w, day);
    final dayFmt = DateFormat(tr('EEE d. M.', 'EEE d MMM'), Lang.locale);
    final timeFmt = DateFormat('HH:mm', Lang.locale);

    return Scaffold(
      appBar: AppBar(title: Text(w.name)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 64,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final d in days)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(dayFmt.format(d)),
                      selected: d == day,
                      onSelected: (_) => setState(() {
                        _day = d;
                        _slot = null;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: slots.isEmpty
                ? MessageView(icon: Icons.event_busy, message: tr('Ni terminov', 'No slots'))
                : GridView.count(
                    crossAxisCount: 3,
                    padding: const EdgeInsets.all(16),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.6,
                    children: [
                      for (final (t, state) in slots)
                        _SlotButton(
                          time: timeFmt.format(t),
                          state: state,
                          selected: t == _slot,
                          onTap: state == SlotState.free ? () => setState(() => _slot = t) : null,
                        ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: _slot == null || vm.busy ? null : _book,
              child: Text(_slot == null ? tr('Izberite termin', 'Choose a slot') : tr('Rezerviraj ${timeFmt.format(_slot!)}', 'Book ${timeFmt.format(_slot!)}')),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotButton extends StatelessWidget {
  const _SlotButton({required this.time, required this.state, required this.selected, this.onTap});
  final String time;
  final SlotState state;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = switch (state) {
      SlotState.free => tr('Prosto', 'Free'),
      SlotState.taken => tr('Zasedeno', 'Taken'),
      SlotState.mine => tr('Vaš termin', 'Your slot'),
      SlotState.past => tr('Minilo', 'Past'),
    };
    final child = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [Text(time), Text(label, style: Theme.of(context).textTheme.labelSmall)],
    );
    return Semantics(
      label: '$time, $label',
      button: true,
      enabled: onTap != null,
      child: selected
          ? FilledButton(onPressed: onTap, child: child)
          : OutlinedButton(onPressed: onTap, child: child),
    );
  }
}
