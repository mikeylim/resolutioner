import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/plan.dart';

class GeminiService {
  late final GenerativeModel _model;

  GeminiService() {
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: apiKey,
    );
  }

  String _getUserFriendlyError(dynamic error) {
    final errorStr = error.toString().toLowerCase();
    if (errorStr.contains('quota') || errorStr.contains('resource_exhausted') || errorStr.contains('429')) {
      return 'AI service quota exceeded. Please try again later or check your API key settings.';
    } else if (errorStr.contains('invalid') && errorStr.contains('key')) {
      return 'Invalid API key. Please check your Gemini API key in settings.';
    } else if (errorStr.contains('network') || errorStr.contains('connection') || errorStr.contains('socket')) {
      return 'Network error. Please check your internet connection and try again.';
    } else if (errorStr.contains('timeout')) {
      return 'Request timed out. Please try again.';
    }
    return 'Unable to get AI analysis. Please try again later.';
  }

  // Analyze if a plan is SMART
  Future<SmartAnalysis> analyzeSmart(String title, String description) async {
    final prompt = '''
Analyze the following goal/plan and evaluate if it meets the SMART criteria.
Return your response as a JSON object with this exact structure:
{
  "isSpecific": true/false,
  "isMeasurable": true/false,
  "isAchievable": true/false,
  "isRealistic": true/false,
  "isTimeBound": true/false,
  "feedback": "Overall feedback about the goal",
  "improvements": ["suggestion 1", "suggestion 2", ...]
}

Goal Title: $title
Goal Description: $description

Respond ONLY with the JSON object, no other text.
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '{}';

      // Extract JSON from response (handle markdown code blocks)
      String jsonStr = text;
      if (text.contains('```json')) {
        jsonStr = text.split('```json')[1].split('```')[0].trim();
      } else if (text.contains('```')) {
        jsonStr = text.split('```')[1].split('```')[0].trim();
      }

      final json = jsonDecode(jsonStr);
      return SmartAnalysis(
        isSpecific: json['isSpecific'] ?? false,
        isMeasurable: json['isMeasurable'] ?? false,
        isAchievable: json['isAchievable'] ?? false,
        isRealistic: json['isRealistic'] ?? false,
        isTimeBound: json['isTimeBound'] ?? false,
        feedback: json['feedback'] ?? 'Unable to analyze',
        improvements: List<String>.from(json['improvements'] ?? []),
      );
    } catch (e) {
      return SmartAnalysis(
        isSpecific: false,
        isMeasurable: false,
        isAchievable: false,
        isRealistic: false,
        isTimeBound: false,
        feedback: _getUserFriendlyError(e),
        improvements: [],
        hasError: true,
      );
    }
  }

  // Get suggestions for plan improvement
  Future<List<String>> getSuggestions(
      String title, String description, PlanType planType) async {
    final prompt = '''
Given the following ${planType.displayName} goal, provide 3-5 actionable suggestions to help achieve it.
Be specific and practical.

Goal Title: $title
Goal Description: $description

Return your response as a JSON array of strings:
["suggestion 1", "suggestion 2", "suggestion 3"]

Respond ONLY with the JSON array, no other text.
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '[]';

      // Extract JSON from response
      String jsonStr = text;
      if (text.contains('```json')) {
        jsonStr = text.split('```json')[1].split('```')[0].trim();
      } else if (text.contains('```')) {
        jsonStr = text.split('```')[1].split('```')[0].trim();
      }

      return List<String>.from(jsonDecode(jsonStr));
    } catch (e) {
      return ['error:${_getUserFriendlyError(e)}'];
    }
  }

  // Analyze why a plan failed and suggest improvements for next time
  Future<String> analyzeFailure(
      String title, String description, String failureReason) async {
    final prompt = '''
A user failed to achieve their goal. Analyze why and provide constructive feedback on how to succeed next time.

Goal Title: $title
Goal Description: $description
Reason for not achieving: $failureReason

Provide:
1. Analysis of what might have gone wrong
2. 3-4 specific, actionable tips for succeeding next time
3. An encouraging message

Keep the response concise but helpful (max 200 words).
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Unable to analyze failure.';
    } catch (e) {
      return 'Error analyzing: $e';
    }
  }

  // Generate plan ideas based on category
  Future<List<String>> generatePlanIdeas(PlanType planType) async {
    final prompt = '''
Generate 5 example ${planType.displayName} goals that are SMART (Specific, Measurable, Achievable, Realistic, Time-bound).
These should be common, practical goals people might set.

Return your response as a JSON array of strings:
["goal 1", "goal 2", "goal 3", "goal 4", "goal 5"]

Respond ONLY with the JSON array, no other text.
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '[]';

      // Extract JSON from response
      String jsonStr = text;
      if (text.contains('```json')) {
        jsonStr = text.split('```json')[1].split('```')[0].trim();
      } else if (text.contains('```')) {
        jsonStr = text.split('```')[1].split('```')[0].trim();
      }

      return List<String>.from(jsonDecode(jsonStr));
    } catch (e) {
      return ['Unable to generate ideas: $e'];
    }
  }
}
