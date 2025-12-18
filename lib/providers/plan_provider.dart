import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/plan.dart';
import '../services/firestore_service.dart';
import '../services/gemini_service.dart';

class PlanProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final GeminiService _geminiService = GeminiService();
  final Uuid _uuid = const Uuid();

  List<Plan> _plans = [];
  bool _isLoading = false;
  String? _error;
  PlanType? _selectedFilter;

  List<Plan> get plans => _selectedFilter == null
      ? _plans
      : _plans.where((p) => p.planType == _selectedFilter).toList();

  bool get isLoading => _isLoading;
  String? get error => _error;
  PlanType? get selectedFilter => _selectedFilter;

  // Initialize and listen to plans
  void init() {
    _firestoreService.getPlans().listen((plans) {
      _plans = plans;
      notifyListeners();
    });
  }

  void setFilter(PlanType? type) {
    _selectedFilter = type;
    notifyListeners();
  }

  // Create a new plan
  Future<Plan> createPlan({
    required String title,
    required String description,
    required PlanType planType,
    DateTime? targetDate,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final plan = Plan(
        id: _uuid.v4(),
        title: title,
        description: description,
        planType: planType,
        createdAt: DateTime.now(),
        targetDate: targetDate,
      );

      await _firestoreService.addPlan(plan);
      _isLoading = false;
      notifyListeners();
      return plan;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // Update a plan
  Future<void> updatePlan(Plan plan) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _firestoreService.updatePlan(plan);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // Delete a plan
  Future<void> deletePlan(String id) async {
    try {
      await _firestoreService.deletePlan(id);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Mark plan as completed or failed
  Future<void> completePlan(String id, {bool success = true, String? failureReason}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final plan = _plans.firstWhere((p) => p.id == id);
      final updatedPlan = plan.copyWith(
        isCompleted: true,
        completedAt: DateTime.now(),
        failureReason: success ? null : failureReason,
      );
      await _firestoreService.updatePlan(updatedPlan);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // Analyze plan with SMART criteria
  Future<SmartAnalysis> analyzeSmartCriteria(String planId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final plan = _plans.firstWhere((p) => p.id == planId);
      final analysis = await _geminiService.analyzeSmart(
        plan.title,
        plan.description,
      );

      // Update the plan with the analysis
      final updatedPlan = plan.copyWith(smartAnalysis: analysis);
      await _firestoreService.updatePlan(updatedPlan);

      _isLoading = false;
      notifyListeners();
      return analysis;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // Get AI suggestions for a plan
  Future<List<String>> getAiSuggestions(String planId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final plan = _plans.firstWhere((p) => p.id == planId);
      final suggestions = await _geminiService.getSuggestions(
        plan.title,
        plan.description,
        plan.planType,
      );

      // Update the plan with suggestions
      final updatedPlan = plan.copyWith(aiSuggestions: suggestions);
      await _firestoreService.updatePlan(updatedPlan);

      _isLoading = false;
      notifyListeners();
      return suggestions;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // Analyze failure and get improvement tips
  Future<String> analyzeFailure(String planId, String failureReason) async {
    _isLoading = true;
    notifyListeners();

    try {
      final plan = _plans.firstWhere((p) => p.id == planId);
      final analysis = await _geminiService.analyzeFailure(
        plan.title,
        plan.description,
        failureReason,
      );

      _isLoading = false;
      notifyListeners();
      return analysis;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  // Generate plan ideas
  Future<List<String>> generatePlanIdeas(PlanType planType) async {
    _isLoading = true;
    notifyListeners();

    try {
      final ideas = await _geminiService.generatePlanIdeas(planType);
      _isLoading = false;
      notifyListeners();
      return ideas;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
