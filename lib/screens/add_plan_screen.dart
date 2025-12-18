import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/plan.dart';
import '../providers/plan_provider.dart';

class AddPlanScreen extends StatefulWidget {
  final Plan? existingPlan;

  const AddPlanScreen({super.key, this.existingPlan});

  @override
  State<AddPlanScreen> createState() => _AddPlanScreenState();
}

class _AddPlanScreenState extends State<AddPlanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  PlanType _selectedType = PlanType.daily;
  DateTime? _targetDate;
  bool _isLoading = false;
  List<String> _planIdeas = [];
  bool _loadingIdeas = false;

  bool get isEditing => widget.existingPlan != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _titleController.text = widget.existingPlan!.title;
      _descriptionController.text = widget.existingPlan!.description;
      _selectedType = widget.existingPlan!.planType;
      _targetDate = widget.existingPlan!.targetDate;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Plan' : 'New Plan'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Plan Type Selection
            Text(
              'Plan Type',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PlanType.values.map((type) {
                final isSelected = _selectedType == type;
                return ChoiceChip(
                  label: Text(type.displayName),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _selectedType = type;
                        _planIdeas = [];
                      });
                    }
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // AI Ideas Button
            OutlinedButton.icon(
              onPressed: _loadingIdeas ? null : _generateIdeas,
              icon: _loadingIdeas
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.lightbulb_outline),
              label: Text(_loadingIdeas ? 'Generating...' : 'Get AI Ideas'),
            ),

            if (_planIdeas.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primaryContainer
                      .withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Suggested ${_selectedType.displayName} Goals:',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ..._planIdeas.map(
                      (idea) => InkWell(
                        onTap: () {
                          setState(() {
                            _titleController.text = idea;
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.arrow_right, size: 20),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  idea,
                                  style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Title Field
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Plan Title',
                hintText: 'What do you want to achieve?',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a title';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Description Field
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Describe your plan in detail...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              maxLines: 4,
            ),

            const SizedBox(height: 16),

            // Target Date
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(
                _targetDate == null
                    ? 'Set Target Date (Optional)'
                    : 'Target: ${DateFormat('MMMM d, yyyy').format(_targetDate!)}',
              ),
              trailing: _targetDate != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _targetDate = null),
                    )
                  : null,
              onTap: _selectDate,
            ),

            const SizedBox(height: 32),

            // Submit Button
            FilledButton(
              onPressed: _isLoading ? null : _savePlan,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(isEditing ? 'Update Plan' : 'Create Plan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 100),
    );

    if (picked != null) {
      setState(() => _targetDate = picked);
    }
  }

  Future<void> _generateIdeas() async {
    setState(() => _loadingIdeas = true);

    try {
      final provider = context.read<PlanProvider>();
      final ideas = await provider.generatePlanIdeas(_selectedType);
      setState(() => _planIdeas = ideas);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _loadingIdeas = false);
    }
  }

  Future<void> _savePlan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final provider = context.read<PlanProvider>();

      if (isEditing) {
        final updatedPlan = widget.existingPlan!.copyWith(
          title: _titleController.text,
          description: _descriptionController.text,
          planType: _selectedType,
          targetDate: _targetDate,
        );
        await provider.updatePlan(updatedPlan);
      } else {
        await provider.createPlan(
          title: _titleController.text,
          description: _descriptionController.text,
          planType: _selectedType,
          targetDate: _targetDate,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing ? 'Plan updated!' : 'Plan created!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }
}
