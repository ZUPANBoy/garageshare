import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../viewmodels/booking_view_model.dart';
import '../widgets/format.dart';
import '../widgets/states.dart';
import 's12_slot_picker_screen.dart';
import '../l10n/lang.dart';

/// S-11 Delavnice: list of workshops, price per hour, tools (US-06).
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
                    child: ListTile(
                      leading: const Icon(Icons.home_repair_service),
                      title: Text(w.name),
                      subtitle: Text([
                        if (w.address.isNotEmpty) w.address,
                        tr('${eur(w.pricePerHourEur)} na uro', '${eur(w.pricePerHourEur)} per hour'),
                        if (w.tools.isNotEmpty) tr('Orodje: ${w.tools.join(', ')}', 'Tools: ${w.tools.join(', ')}'),
                      ].join('\n')),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => SlotPickerScreen(workshopId: w.id)),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
