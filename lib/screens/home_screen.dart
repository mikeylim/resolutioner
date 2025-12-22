import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/plan.dart';
import '../providers/plan_provider.dart';
import 'add_plan_screen.dart';
import 'plan_detail_screen.dart';
import 'calendar_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  bool _isSelectionMode = false;
  final Set<String> _selectedPlanIds = {};

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedPlanIds.clear();
      }
    });
  }

  void _togglePlanSelection(String planId) {
    setState(() {
      if (_selectedPlanIds.contains(planId)) {
        _selectedPlanIds.remove(planId);
        if (_selectedPlanIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedPlanIds.add(planId);
      }
    });
  }

  void _selectAll(List<Plan> plans) {
    setState(() {
      _selectedPlanIds.addAll(plans.map((p) => p.id));
    });
  }

  Future<void> _deleteSelectedPlans() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Plans?'),
        content: Text(
          'Are you sure you want to delete ${_selectedPlanIds.length} plan(s)? This action cannot be undone.',
        ),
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

    if (confirmed == true && mounted) {
      final provider = context.read<PlanProvider>();
      for (final id in _selectedPlanIds) {
        await provider.deletePlan(id);
      }
      setState(() {
        _selectedPlanIds.clear();
        _isSelectionMode = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Plans deleted')),
        );
      }
    }
  }

  Future<void> _deletePlan(Plan plan) async {
    final provider = context.read<PlanProvider>();
    await provider.deletePlan(plan.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${plan.title} deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              // Note: Undo would require storing the plan temporarily
              // For MVP, we'll just show the message
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _isSelectionMode ? _buildSelectionAppBar() : _buildNormalAppBar(),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildListView(),
          CalendarScreen(
            onDeletePlan: _deletePlan,
          ),
        ],
      ),
      bottomNavigationBar: _isSelectionMode
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.list_alt_outlined),
                  selectedIcon: Icon(Icons.list_alt),
                  label: 'Plans',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month),
                  label: 'Calendar',
                ),
              ],
            ),
      floatingActionButton: _isSelectionMode
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddPlanScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('New Plan'),
            ),
    );
  }

  AppBar _buildNormalAppBar() {
    return AppBar(
      title: Image.asset(
        'assets/images/top-logo.png',
        height: 40,
        fit: BoxFit.contain,
      ),
      centerTitle: true,
      actions: [
        if (_selectedIndex == 0)
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(context),
          ),
      ],
    );
  }

  AppBar _buildSelectionAppBar() {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: _toggleSelectionMode,
      ),
      title: Text('${_selectedPlanIds.length} selected'),
      actions: [
        Consumer<PlanProvider>(
          builder: (context, provider, child) {
            return IconButton(
              icon: const Icon(Icons.select_all),
              onPressed: () => _selectAll(provider.plans),
              tooltip: 'Select all',
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.delete),
          onPressed: _selectedPlanIds.isEmpty ? null : _deleteSelectedPlans,
          tooltip: 'Delete selected',
        ),
      ],
    );
  }

  Widget _buildListView() {
    return Consumer<PlanProvider>(
      builder: (context, provider, child) {
        if (provider.plans.isEmpty) {
          return _buildEmptyState(context);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: provider.plans.length,
          itemBuilder: (context, index) {
            final plan = provider.plans[index];
            return _buildDismissiblePlanCard(context, plan);
          },
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.flag_outlined,
            size: 80,
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No plans yet',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first plan to get started!',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildDismissiblePlanCard(BuildContext context, Plan plan) {
    final isSelected = _selectedPlanIds.contains(plan.id);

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
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: _buildPlanCard(context, plan, isSelected),
    );
  }

  Widget _buildPlanCard(BuildContext context, Plan plan, bool isSelected) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isSelected ? colorScheme.primaryContainer.withValues(alpha: 0.3) : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (_isSelectionMode) {
            _togglePlanSelection(plan.id);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PlanDetailScreen(plan: plan)),
            );
          }
        },
        onLongPress: () {
          if (!_isSelectionMode) {
            setState(() {
              _isSelectionMode = true;
              _selectedPlanIds.add(plan.id);
            });
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              if (_isSelectionMode) ...[
                Checkbox(
                  value: isSelected,
                  onChanged: (_) => _togglePlanSelection(plan.id),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getPlanTypeColor(plan.planType).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            plan.planType.displayName,
                            style: TextStyle(
                              fontSize: 12,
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
                            size: 20,
                          ),
                        if (plan.smartAnalysis != null) ...[
                          const SizedBox(width: 8),
                          _buildSmartBadge(plan.smartAnalysis!),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      plan.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            decoration:
                                plan.isCompleted ? TextDecoration.lineThrough : null,
                          ),
                    ),
                    if (plan.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        plan.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 14,
                          color: colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('MMM d, yyyy').format(plan.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                        if (plan.targetDate != null) ...[
                          const SizedBox(width: 16),
                          Icon(
                            Icons.flag,
                            size: 14,
                            color: colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('MMM d, yyyy').format(plan.targetDate!),
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmartBadge(SmartAnalysis analysis) {
    final score = analysis.score;
    final color = score >= 4
        ? Colors.green
        : score >= 3
            ? Colors.orange
            : Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'SMART $score/5',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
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

  void _showFilterDialog(BuildContext context) {
    final provider = context.read<PlanProvider>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.8,
        expand: false,
        builder: (context, scrollController) => SafeArea(
          child: ListView(
            controller: scrollController,
            children: [
              ListTile(
                leading: const Icon(Icons.clear_all),
                title: const Text('All Plans'),
                selected: provider.selectedFilter == null,
                onTap: () {
                  provider.setFilter(null);
                  Navigator.pop(context);
                },
              ),
              const Divider(),
              ...PlanType.values.map(
                (type) => ListTile(
                  leading: Icon(
                    Icons.circle,
                    color: _getPlanTypeColor(type),
                    size: 16,
                  ),
                  title: Text(type.displayName),
                  selected: provider.selectedFilter == type,
                  onTap: () {
                    provider.setFilter(type);
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
