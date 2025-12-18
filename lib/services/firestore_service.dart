import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/plan.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'plans';

  // Create a new plan
  Future<void> addPlan(Plan plan) async {
    await _db.collection(_collection).doc(plan.id).set(plan.toMap());
  }

  // Get all plans
  Stream<List<Plan>> getPlans() {
    return _db
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Plan.fromMap(doc.data())).toList());
  }

  // Get plans by type
  Stream<List<Plan>> getPlansByType(PlanType type) {
    return _db
        .collection(_collection)
        .where('planType', isEqualTo: type.index)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Plan.fromMap(doc.data())).toList());
  }

  // Get a single plan
  Future<Plan?> getPlan(String id) async {
    final doc = await _db.collection(_collection).doc(id).get();
    if (doc.exists) {
      return Plan.fromMap(doc.data()!);
    }
    return null;
  }

  // Update a plan
  Future<void> updatePlan(Plan plan) async {
    await _db.collection(_collection).doc(plan.id).update(plan.toMap());
  }

  // Delete a plan
  Future<void> deletePlan(String id) async {
    await _db.collection(_collection).doc(id).delete();
  }

  // Mark plan as completed
  Future<void> completePlan(String id, {String? failureReason}) async {
    await _db.collection(_collection).doc(id).update({
      'isCompleted': true,
      'completedAt': Timestamp.fromDate(DateTime.now()),
      'failureReason': failureReason,
    });
  }

  // Update SMART analysis
  Future<void> updateSmartAnalysis(String id, SmartAnalysis analysis) async {
    await _db.collection(_collection).doc(id).update({
      'smartAnalysis': analysis.toMap(),
    });
  }

  // Update AI suggestions
  Future<void> updateAiSuggestions(String id, List<String> suggestions) async {
    await _db.collection(_collection).doc(id).update({
      'aiSuggestions': suggestions,
    });
  }
}
