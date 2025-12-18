import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/plan.dart';
import '../providers/plan_provider.dart';
import 'add_plan_screen.dart';

class PlanDetailScreen extends StatefulWidget {
  final Plan plan;

  const PlanDetailScreen({super.key, required this.plan});

  @override
  State<PlanDetailScreen> createState() => _PlanDetailScreenState();
}

class _PlanDetailScreenState extends State<PlanDetailScreen> {
  bool _analyzingSmarts = false;
  bool _loadingSuggestions = false;
  String? _failureAnalysis;

  @override
  Widget build(BuildContext context) {
    return Consumer<PlanProvider>(
      builder: (context, provider, child) {
        // Get the latest version of the plan from the provider
        final plan = provider.plans.firstWhere(
          (p) => p.id == widget.plan.id,
          orElse: () => widget.plan,
        );

        return Scaffold(
          appBar: AppBar(
            title: const Text('Plan Details'),
            actions: [
              if (!plan.isCompleted) ...[
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddPlanScreen(existingPlan: plan),
                    ),
                  ),
                ),
              ],
              PopupMenuButton(
                itemBuilder: (context) => [
                  if (!plan.isCompleted) ...[
                    const PopupMenuItem(
                      value: 'complete',
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green),
                          SizedBox(width: 8),
                          Text('Mark Completed'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'failed',
                      child: Row(
                        children: [
                          Icon(Icons.cancel, color: Colors.orange),
                          SizedBox(width: 8),
                          Text('Mark as Not Achieved'),
                        ],
                      ),
                    ),
                  ],
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Delete'),
                      ],
                    ),
                  ),
                ],
                onSelected: (value) => _handleMenuAction(value, plan),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Status Badge
              if (plan.isCompleted)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: (plan.failureReason == null
                            ? Colors.green
                            : Colors.orange)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: plan.failureReason == null
                          ? Colors.green
                          : Colors.orange,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        plan.failureReason == null
                            ? Icons.check_circle
                            : Icons.info_outline,
                        color: plan.failureReason == null
                            ? Colors.green
                            : Colors.orange,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          plan.failureReason == null
                              ? 'Completed on ${DateFormat('MMM d, yyyy').format(plan.completedAt!)}'
                              : 'Not achieved - ${plan.failureReason}',
                        ),
                      ),
                    ],
                  ),
                ),

              // Plan Type & Title
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      plan.planType.displayName,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                plan.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),

              if (plan.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  plan.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],

              const SizedBox(height: 16),

              // Dates
              _buildInfoRow(
                context,
                Icons.calendar_today,
                'Created',
                DateFormat('MMMM d, yyyy').format(plan.createdAt),
              ),
              if (plan.targetDate != null)
                _buildInfoRow(
                  context,
                  Icons.flag,
                  'Target',
                  DateFormat('MMMM d, yyyy').format(plan.targetDate!),
                ),

              const Divider(height: 32),

              // SMART Analysis Section
              _buildSectionHeader(context, 'SMART Analysis'),
              const SizedBox(height: 12),

              if (plan.smartAnalysis != null && !plan.smartAnalysis!.hasError) ...[
                _buildSmartGrid(plan.smartAnalysis!),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Feedback:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(plan.smartAnalysis!.feedback),
                      if (plan.smartAnalysis!.improvements.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Suggested Improvements:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        ...plan.smartAnalysis!.improvements.map(
                          (i) => Padding(
                            padding: const EdgeInsets.only(left: 8, top: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• '),
                                Expanded(child: Text(i)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _analyzingSmarts ? null : () => _analyzeSmarts(plan),
                  icon: _analyzingSmarts
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh, size: 18),
                  label: Text(
                    _analyzingSmarts ? 'Refreshing...' : 'Refresh Analysis',
                  ),
                ),
              ] else if (plan.smartAnalysis != null && plan.smartAnalysis!.hasError) ...[
                _buildErrorCard(
                  context,
                  plan.smartAnalysis!.feedback,
                  onRetry: () => _analyzeSmarts(plan),
                  isLoading: _analyzingSmarts,
                ),
              ] else
                OutlinedButton.icon(
                  onPressed: _analyzingSmarts ? null : () => _analyzeSmarts(plan),
                  icon: _analyzingSmarts
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.analytics),
                  label: Text(
                    _analyzingSmarts ? 'Analyzing...' : 'Analyze SMART Criteria',
                  ),
                ),

              const Divider(height: 32),

              // AI Suggestions Section
              _buildSectionHeader(context, 'AI Suggestions'),
              const SizedBox(height: 12),

              if (plan.aiSuggestions.isNotEmpty &&
                  plan.aiSuggestions.length == 1 &&
                  plan.aiSuggestions[0].startsWith('error:')) ...[
                _buildErrorCard(
                  context,
                  plan.aiSuggestions[0].substring(6),
                  onRetry: () => _loadSuggestions(plan),
                  isLoading: _loadingSuggestions,
                ),
              ] else if (plan.aiSuggestions.isNotEmpty) ...[
                ...plan.aiSuggestions.asMap().entries.map(
                      (entry) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            radius: 14,
                            child: Text(
                              '${entry.key + 1}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          title: Text(entry.value),
                        ),
                      ),
                    ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _loadingSuggestions ? null : () => _loadSuggestions(plan),
                  icon: _loadingSuggestions
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh, size: 18),
                  label: Text(
                    _loadingSuggestions ? 'Refreshing...' : 'Refresh Suggestions',
                  ),
                ),
              ] else
                OutlinedButton.icon(
                  onPressed:
                      _loadingSuggestions ? null : () => _loadSuggestions(plan),
                  icon: _loadingSuggestions
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.lightbulb),
                  label: Text(
                    _loadingSuggestions
                        ? 'Getting suggestions...'
                        : 'Get AI Suggestions',
                  ),
                ),

              // Failure Analysis Section (if failed)
              if (plan.isCompleted && plan.failureReason != null) ...[
                const Divider(height: 32),
                _buildSectionHeader(context, 'Improvement Analysis'),
                const SizedBox(height: 12),
                if (_failureAnalysis != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(_failureAnalysis!),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () => _analyzeFailure(plan),
                    icon: const Icon(Icons.psychology),
                    label: const Text('Analyze How to Improve'),
                  ),
              ],

              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(
      BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );
  }

  Widget _buildSmartGrid(SmartAnalysis analysis) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildSmartChip('Specific', analysis.isSpecific),
        _buildSmartChip('Measurable', analysis.isMeasurable),
        _buildSmartChip('Achievable', analysis.isAchievable),
        _buildSmartChip('Realistic', analysis.isRealistic),
        _buildSmartChip('Time-bound', analysis.isTimeBound),
      ],
    );
  }

  Widget _buildSmartChip(String label, bool isValid) {
    return Chip(
      avatar: Icon(
        isValid ? Icons.check_circle : Icons.cancel,
        color: isValid ? Colors.green : Colors.red,
        size: 18,
      ),
      label: Text(label),
      backgroundColor:
          (isValid ? Colors.green : Colors.red).withValues(alpha: 0.1),
    );
  }

  Widget _buildErrorCard(
    BuildContext context,
    String errorMessage, {
    required VoidCallback onRetry,
    required bool isLoading,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange[700], size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  errorMessage,
                  style: TextStyle(color: Colors.orange[900]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isLoading ? null : onRetry,
            icon: isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            label: Text(isLoading ? 'Retrying...' : 'Try Again'),
          ),
        ],
      ),
    );
  }

  Future<void> _analyzeSmarts(Plan plan) async {
    setState(() => _analyzingSmarts = true);
    try {
      await context.read<PlanProvider>().analyzeSmartCriteria(plan.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _analyzingSmarts = false);
    }
  }

  Future<void> _loadSuggestions(Plan plan) async {
    setState(() => _loadingSuggestions = true);
    try {
      await context.read<PlanProvider>().getAiSuggestions(plan.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _loadingSuggestions = false);
    }
  }

  Future<void> _analyzeFailure(Plan plan) async {
    try {
      final analysis = await context
          .read<PlanProvider>()
          .analyzeFailure(plan.id, plan.failureReason!);
      setState(() => _failureAnalysis = analysis);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _handleMenuAction(String action, Plan plan) async {
    switch (action) {
      case 'complete':
        await context.read<PlanProvider>().completePlan(plan.id, success: true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Plan marked as completed!')),
          );
        }
        break;

      case 'failed':
        final reason = await _showFailureReasonDialog();
        if (reason != null && mounted) {
          await context
              .read<PlanProvider>()
              .completePlan(plan.id, success: false, failureReason: reason);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Plan marked as not achieved')),
            );
          }
        }
        break;

      case 'delete':
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Plan?'),
            content:
                const Text('This action cannot be undone. Are you sure?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red,
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        );

        if (confirm == true && mounted) {
          await context.read<PlanProvider>().deletePlan(plan.id);
          if (mounted) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Plan deleted')),
            );
          }
        }
        break;
    }
  }

  Future<String?> _showFailureReasonDialog() async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('What happened?'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Why wasn\'t this plan achieved?',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
