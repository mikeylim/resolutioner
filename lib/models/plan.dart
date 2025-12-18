import 'package:cloud_firestore/cloud_firestore.dart';

enum PlanType {
  daily,
  weekly,
  monthly,
  shortTerm, // 3-6 months
  oneYear, // New Year's Resolution
  threeYear,
  fiveYear,
  tenYear,
  lifelong,
}

extension PlanTypeExtension on PlanType {
  String get displayName {
    switch (this) {
      case PlanType.daily:
        return 'Daily';
      case PlanType.weekly:
        return 'Weekly';
      case PlanType.monthly:
        return 'Monthly';
      case PlanType.shortTerm:
        return 'Short Term (3-6 months)';
      case PlanType.oneYear:
        return '1 Year';
      case PlanType.threeYear:
        return '3 Year';
      case PlanType.fiveYear:
        return '5 Year';
      case PlanType.tenYear:
        return '10 Year';
      case PlanType.lifelong:
        return 'Lifelong';
    }
  }
}

class Plan {
  final String id;
  final String title;
  final String description;
  final PlanType planType;
  final DateTime createdAt;
  final DateTime? targetDate;
  final bool isCompleted;
  final DateTime? completedAt;
  final SmartAnalysis? smartAnalysis;
  final String? failureReason;
  final List<String> aiSuggestions;

  Plan({
    required this.id,
    required this.title,
    required this.description,
    required this.planType,
    required this.createdAt,
    this.targetDate,
    this.isCompleted = false,
    this.completedAt,
    this.smartAnalysis,
    this.failureReason,
    this.aiSuggestions = const [],
  });

  Plan copyWith({
    String? id,
    String? title,
    String? description,
    PlanType? planType,
    DateTime? createdAt,
    DateTime? targetDate,
    bool? isCompleted,
    DateTime? completedAt,
    SmartAnalysis? smartAnalysis,
    String? failureReason,
    List<String>? aiSuggestions,
  }) {
    return Plan(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      planType: planType ?? this.planType,
      createdAt: createdAt ?? this.createdAt,
      targetDate: targetDate ?? this.targetDate,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      smartAnalysis: smartAnalysis ?? this.smartAnalysis,
      failureReason: failureReason ?? this.failureReason,
      aiSuggestions: aiSuggestions ?? this.aiSuggestions,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'planType': planType.index,
      'createdAt': Timestamp.fromDate(createdAt),
      'targetDate': targetDate != null ? Timestamp.fromDate(targetDate!) : null,
      'isCompleted': isCompleted,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'smartAnalysis': smartAnalysis?.toMap(),
      'failureReason': failureReason,
      'aiSuggestions': aiSuggestions,
    };
  }

  factory Plan.fromMap(Map<String, dynamic> map) {
    return Plan(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      planType: PlanType.values[map['planType'] ?? 0],
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      targetDate: map['targetDate'] != null
          ? (map['targetDate'] as Timestamp).toDate()
          : null,
      isCompleted: map['isCompleted'] ?? false,
      completedAt: map['completedAt'] != null
          ? (map['completedAt'] as Timestamp).toDate()
          : null,
      smartAnalysis: map['smartAnalysis'] != null
          ? SmartAnalysis.fromMap(map['smartAnalysis'])
          : null,
      failureReason: map['failureReason'],
      aiSuggestions: List<String>.from(map['aiSuggestions'] ?? []),
    );
  }
}

class SmartAnalysis {
  final bool isSpecific;
  final bool isMeasurable;
  final bool isAchievable;
  final bool isRealistic;
  final bool isTimeBound;
  final String feedback;
  final List<String> improvements;
  final bool hasError;

  SmartAnalysis({
    required this.isSpecific,
    required this.isMeasurable,
    required this.isAchievable,
    required this.isRealistic,
    required this.isTimeBound,
    required this.feedback,
    this.improvements = const [],
    this.hasError = false,
  });

  bool get isSmart =>
      isSpecific && isMeasurable && isAchievable && isRealistic && isTimeBound;

  int get score =>
      [isSpecific, isMeasurable, isAchievable, isRealistic, isTimeBound]
          .where((e) => e)
          .length;

  Map<String, dynamic> toMap() {
    return {
      'isSpecific': isSpecific,
      'isMeasurable': isMeasurable,
      'isAchievable': isAchievable,
      'isRealistic': isRealistic,
      'isTimeBound': isTimeBound,
      'feedback': feedback,
      'improvements': improvements,
      'hasError': hasError,
    };
  }

  factory SmartAnalysis.fromMap(Map<String, dynamic> map) {
    return SmartAnalysis(
      isSpecific: map['isSpecific'] ?? false,
      isMeasurable: map['isMeasurable'] ?? false,
      isAchievable: map['isAchievable'] ?? false,
      isRealistic: map['isRealistic'] ?? false,
      isTimeBound: map['isTimeBound'] ?? false,
      feedback: map['feedback'] ?? '',
      improvements: List<String>.from(map['improvements'] ?? []),
      hasError: map['hasError'] ?? false,
    );
  }
}
