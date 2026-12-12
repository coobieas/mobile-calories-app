import 'package:finance_app/core/utils/dates.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// "‹ December 2026 ›" selector for month-based screens.
class MonthSwitcher extends StatelessWidget {
  const new({required this.month, required this.onChanged, super.key});

  final DateRange month;
  final ValueChanged<DateRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final label = DateFormat.yMMMM(locale).format(month.start);
    final isCurrent = month == DateRange.month(DateTime.now());
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          key: const Key('previousMonth'),
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onChanged(month.previousMonth),
        ),
        SizedBox(
          width: 180,
          child: Text(
            '${label[0].toUpperCase()}${label.substring(1)}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          key: const Key('nextMonth'),
          icon: const Icon(Icons.chevron_right),
          onPressed: isCurrent ? null : () => onChanged(month.nextMonth),
        ),
      ],
    );
  }
}
