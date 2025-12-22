import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../models/plan.dart';
import '../providers/plan_provider.dart';
import 'plan_detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  final Future<void> Function(Plan plan)? onDeletePlan;

  const CalendarScreen({super.key, this.onDeletePlan});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  // Group plans by their target date
  Map<DateTime, List<Plan>> _groupPlansByDate(List<Plan> plans) {
    final Map<DateTime, List<Plan>> grouped = {};
    for (final plan in plans) {
      if (plan.targetDate != null) {
        final date = DateTime(
          plan.targetDate!.year,
          plan.targetDate!.month,
          plan.targetDate!.day,
        );
        grouped.putIfAbsent(date, () => []);
        grouped[date]!.add(plan);
      }
    }
    return grouped;
  }

  // Get plans for a specific day
  List<Plan> _getPlansForDay(DateTime day, Map<DateTime, List<Plan>> groupedPlans) {
    final normalizedDay = DateTime(day.year, day.month, day.day);
    return groupedPlans[normalizedDay] ?? [];
  }

  Future<void> _deletePlan(Plan plan) async {
    if (widget.onDeletePlan != null) {
      await widget.onDeletePlan!(plan);
    } else {
      final provider = context.read<PlanProvider>();
      await provider.deletePlan(plan.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${plan.title} deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PlanProvider>(
      builder: (context, provider, child) {
        final groupedPlans = _groupPlansByDate(provider.plans);
        final selectedDayPlans = _selectedDay != null
            ? _getPlansForDay(_selectedDay!, groupedPlans)
            : <Plan>[];

        return Column(
          children: [
            TableCalendar<Plan>(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              calendarFormat: _calendarFormat,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              eventLoader: (day) => _getPlansForDay(day, groupedPlans),
              startingDayOfWeek: StartingDayOfWeek.sunday,
              calendarStyle: CalendarStyle(
                markersMaxCount: 3,
                markerDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                outsideDaysVisible: false,
              ),
              headerStyle: HeaderStyle(
                formatButtonVisible: true,
                titleCentered: true,
                formatButtonShowsNext: false,
                formatButtonDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, date, events) {
                  if (events.isEmpty) return null;
                  return Positioned(
                    bottom: 1,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: events.take(3).map((plan) {
                        return Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 0.5),
                          decoration: BoxDecoration(
                            color: _getPlanTypeColor(plan.planType),
                            shape: BoxShape.circle,
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onFormatChanged: (format) {
                setState(() {
                  _calendarFormat = format;
                });
              },
              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
              },
            ),
            const SizedBox(height: 8),
            Expanded(
              child: selectedDayPlans.isEmpty
                  ? _buildEmptyDayState()
                  : _buildPlansList(selectedDayPlans),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyDayState() {
    final dateStr = _selectedDay != null
        ? DateFormat('MMMM d, yyyy').format(_selectedDay!)
        : 'this day';
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_available,
            size: 48,
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            'No plans for $dateStr',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Plans with target dates will appear here',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlansList(List<Plan> plans) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: plans.length,
      itemBuilder: (context, index) {
        final plan = plans[index];
        return _buildDismissiblePlanCard(context, plan);
      },
    );
  }

  Widget _buildDismissiblePlanCard(BuildContext context, Plan plan) {
    return Dismissible(
      key: Key(plan.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Plan?'),
            content: Text('Are you sure you want to delete "${plan.title}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) => _deletePlan(plan),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: _buildPlanCard(context, plan),
    );
  }

  Widget _buildPlanCard(BuildContext context, Plan plan) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PlanDetailScreen(plan: plan)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  color: _getPlanTypeColor(plan.planType),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _getPlanTypeColor(plan.planType).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            plan.planType.displayName,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: _getPlanTypeColor(plan.planType),
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (plan.isCompleted)
                          Icon(
                            plan.failureReason == null
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: plan.failureReason == null
                                ? Colors.green
                                : Colors.orange,
                            size: 16,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      plan.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            decoration: plan.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (plan.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        plan.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  Color _getPlanTypeColor(PlanType type) {
    switch (type) {
      case PlanType.daily:
        return Colors.blue;
      case PlanType.weekly:
        return Colors.teal;
      case PlanType.monthly:
        return Colors.green;
      case PlanType.shortTerm:
        return Colors.orange;
      case PlanType.oneYear:
        return Colors.purple;
      case PlanType.threeYear:
        return Colors.indigo;
      case PlanType.fiveYear:
        return Colors.deepPurple;
      case PlanType.tenYear:
        return Colors.pink;
      case PlanType.lifelong:
        return Colors.red;
    }
  }
}
