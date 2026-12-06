import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/booking.dart';
import '../viewmodels/booking_view_model.dart';
import '../widgets/states.dart';
import '../l10n/lang.dart';

/// S-14 Moje rezervacije: bookings (live), "Prekliči" (US-06, US-12).
class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<BookingViewModel>().loadWorkshops();
  }

  Future<void> _cancel(Booking b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Prekliči rezervacijo?', 'Cancel the booking?')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(tr('Ne', 'No'))),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(tr('Prekliči', 'Cancel'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final error = await context.read<BookingViewModel>().cancel(b);
    if (mounted) showSnack(context, error ?? tr('Rezervacija preklicana', 'Booking cancelled'));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookingViewModel>();
    final fmt = DateFormat(tr('EEEE, d. M. yyyy, HH:mm', 'EEEE d MMM yyyy, HH:mm'), Lang.locale);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Moje rezervacije', 'My bookings'))),
      body: vm.myLoading
          ? const LoadingView()
          : vm.myError != null
          ? ErrorView(message: vm.myError!)
          : vm.myBookings.isEmpty
          ? MessageView(icon: Icons.event_available, message: tr('Ni rezervacij', 'No bookings'))
          : ListView(
              children: [
                for (final b in vm.myBookings)
                  ListTile(
                    leading: const Icon(Icons.event),
                    title: Text(vm.workshopById(b.workshopId)?.name ?? b.workshopId),
                    subtitle: Text(
                      '${fmt.format(b.startAt)}${b.startAt.isBefore(vm.now) ? tr(' · minilo', ' · past') : ''}',
                    ),
                    trailing: b.startAt.isBefore(vm.now)
                        ? null
                        : TextButton(onPressed: () => _cancel(b), child: Text(tr('Prekliči', 'Cancel'))),
                  ),
              ],
            ),
    );
  }
}
