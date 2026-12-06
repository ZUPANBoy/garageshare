import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/rating.dart';
import '../models/booking.dart';
import '../viewmodels/booking_view_model.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 's12_slot_picker_screen.dart';
import '../l10n/lang.dart';

/// "4,0 ★ (1 ocena)" / "4.0 ★ (1 rating)", or "Še ni ocen" (US-14).
String ratingText(RatingSummary r) {
  if (r.count == 0) return tr('Še ni ocen', 'No ratings yet');
  final avg = NumberFormat('0.0', Lang.locale).format(r.average);
  final n = r.count;
  final m = n % 100;
  final word = m == 1 ? 'ocena' : m == 2 ? 'oceni' : (m == 3 || m == 4) ? 'ocene' : 'ocen';
  return tr('$avg ★ ($n $word)', '$avg ★ ($n ${n == 1 ? 'rating' : 'ratings'})');
}

/// S-11 Delavnice: list of workshops, price per hour, tools, rating and "Oceni" (US-06, US-14).
class WorkshopsScreen extends StatefulWidget {
  const WorkshopsScreen({super.key});

  @override
  State<WorkshopsScreen> createState() => _WorkshopsScreenState();
}

class _WorkshopsScreenState extends State<WorkshopsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<BookingViewModel>().loadWorkshops();
  }

  Future<void> _rate(Workshop w) async {
    final vm = context.read<BookingViewModel>();
    final stars = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Oceni: ${w.name}', 'Rate: ${w.name}')),
        content: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: tr('$i od 5', '$i of 5'),
                icon: Icon(i <= (vm.myStars(w.id) ?? 0) ? Icons.star : Icons.star_border),
                onPressed: () => Navigator.of(ctx).pop(i),
              ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(tr('Zapri', 'Close'))),
        ],
      ),
    );
    if (stars == null || !mounted) return;
    final error = await vm.rate(w, stars);
    if (mounted) showSnack(context, error ?? tr('Hvala za oceno', 'Thank you for the rating'));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookingViewModel>();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Delavnice', 'Workshops'))),
      body: vm.workshopsLoading
          ? const LoadingView()
          : vm.workshopsError != null
          ? ErrorView(message: vm.workshopsError!)
          : vm.workshops.isEmpty
          ? MessageView(icon: Icons.home_repair_service_outlined, message: tr('Ni delavnic', 'No workshops'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final w in vm.workshops)
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                      leading: const Icon(Icons.home_repair_service),
                      title: Text(w.name),
                      subtitle: Text([
                        if (w.address.isNotEmpty) w.address,
                        tr('${eur(w.pricePerHourEur)} na uro', '${eur(w.pricePerHourEur)} per hour'),
                        if (w.tools.isNotEmpty) tr('Orodje: ${w.tools.join(', ')}', 'Tools: ${w.tools.join(', ')}'),
                        ratingText(vm.ratingOf(w.id)),
                      ].join('\n')),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => SlotPickerScreen(workshopId: w.id)),
                      ),
                    ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: TextButton.icon(
                              icon: const Icon(Icons.star_outline),
                              label: Text(tr('Oceni', 'Rate')),
                              onPressed: () => _rate(w),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
