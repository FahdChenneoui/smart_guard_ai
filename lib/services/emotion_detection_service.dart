import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

enum EmotionType { happy, sad, angry, surprised, neutral, unknown }

class EmotionData {
  final EmotionType emotion;
  final double confidence;
  final Map<String, double> probabilities;
  final DateTime timestamp;

  EmotionData({
    required this.emotion,
    required this.confidence,
    required this.probabilities,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  String get emotionName => emotion.toString().split('.').last.toUpperCase();

  String get emoji {
    switch (emotion) {
      case EmotionType.happy:
        return '😊';
      case EmotionType.sad:
        return '😢';
      case EmotionType.angry:
        return '😠';
      case EmotionType.surprised:
        return '😲';
      case EmotionType.neutral:
        return '😐';
      case EmotionType.unknown:
        return '❓';
    }
  }
}

class EmotionDetectionService extends ChangeNotifier {
  EmotionData? _currentEmotion;
  final List<EmotionData> _emotionHistory = [];
  bool _isAnalyzing = false;

  // Thresholds for emotion detection
  static const double _smilingThreshold = 0.7;
  static const double _eyesClosedThreshold = 0.3;
  static const double _neutralThreshold = 0.5;

  // Getters
  EmotionData? get currentEmotion => _currentEmotion;
  List<EmotionData> get emotionHistory => List.unmodifiable(_emotionHistory);
  bool get isAnalyzing => _isAnalyzing;

  // Get emotion statistics
  Map<EmotionType, int> get emotionCounts {
    final counts = <EmotionType, int>{};
    for (var emotion in EmotionType.values) {
      counts[emotion] =
          _emotionHistory.where((e) => e.emotion == emotion).length;
    }
    return counts;
  }

  EmotionType get dominantEmotion {
    if (_emotionHistory.isEmpty) return EmotionType.unknown;

    final counts = emotionCounts;
    return counts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  // Analyze emotion from face
  EmotionData analyzeEmotion(Face face) {
    _isAnalyzing = true;

    final smilingProb = face.smilingProbability ?? 0.0;
    final leftEyeProb = face.leftEyeOpenProbability ?? 1.0;
    final rightEyeProb = face.rightEyeOpenProbability ?? 1.0;
    final avgEyeOpen = (leftEyeProb + rightEyeProb) / 2;

    // Head angles
    final headY = (face.headEulerAngleY ?? 0).abs();
    final headZ = (face.headEulerAngleZ ?? 0).abs();

    // Calculate emotion probabilities
    Map<String, double> probabilities = {};
    EmotionType detectedEmotion;
    double confidence;

    // Happy detection - high smile probability
    if (smilingProb > _smilingThreshold && avgEyeOpen > 0.5) {
      detectedEmotion = EmotionType.happy;
      confidence = smilingProb;
      probabilities['happy'] = smilingProb;
      probabilities['neutral'] = 1 - smilingProb;
    }
    // Surprised detection - wide eyes, slight smile or no smile
    else if (avgEyeOpen > 0.9 && smilingProb < 0.4) {
      detectedEmotion = EmotionType.surprised;
      confidence = avgEyeOpen;
      probabilities['surprised'] = avgEyeOpen;
      probabilities['neutral'] = 1 - avgEyeOpen;
    }
    // Sad detection - eyes partially closed, no smile
    else if (avgEyeOpen < _eyesClosedThreshold && smilingProb < 0.3) {
      detectedEmotion = EmotionType.sad;
      confidence = (1 - avgEyeOpen) * 0.8; // Lower confidence for sad
      probabilities['sad'] = confidence;
      probabilities['neutral'] = 1 - confidence;
    }
    // Angry detection - squinting eyes, head tilt, no smile
    else if (avgEyeOpen < 0.6 &&
        smilingProb < 0.2 &&
        (headY > 15 || headZ > 15)) {
      detectedEmotion = EmotionType.angry;
      confidence = 0.6; // Moderate confidence
      probabilities['angry'] = confidence;
      probabilities['neutral'] = 1 - confidence;
    }
    // Neutral - everything else
    else {
      detectedEmotion = EmotionType.neutral;
      confidence = _neutralThreshold;
      probabilities['neutral'] = confidence;
      probabilities['happy'] = smilingProb;
    }

    final emotionData = EmotionData(
      emotion: detectedEmotion,
      confidence: confidence,
      probabilities: probabilities,
    );

    _currentEmotion = emotionData;
    _addToHistory(emotionData);
    _isAnalyzing = false;
    notifyListeners();

    return emotionData;
  }

  // Add emotion to history (keep last 100)
  void _addToHistory(EmotionData emotion) {
    _emotionHistory.add(emotion);
    if (_emotionHistory.length > 100) {
      _emotionHistory.removeAt(0);
    }
  }

  // Get emotion trend (last N emotions)
  List<EmotionData> getRecentEmotions(int count) {
    if (_emotionHistory.length <= count) {
      return List.from(_emotionHistory);
    }
    return _emotionHistory.sublist(_emotionHistory.length - count);
  }

  // Calculate average confidence for an emotion type
  double getAverageConfidence(EmotionType emotion) {
    final emotions =
        _emotionHistory.where((e) => e.emotion == emotion).toList();
    if (emotions.isEmpty) return 0.0;

    final sum = emotions.fold<double>(0, (sum, e) => sum + e.confidence);
    return sum / emotions.length;
  }

  // Get emotion percentage
  double getEmotionPercentage(EmotionType emotion) {
    if (_emotionHistory.isEmpty) return 0.0;

    final count = _emotionHistory.where((e) => e.emotion == emotion).length;
    return (count / _emotionHistory.length) * 100;
  }

  // Detect emotion change
  bool hasEmotionChanged() {
    if (_emotionHistory.length < 2) return false;

    return _emotionHistory[_emotionHistory.length - 1].emotion !=
        _emotionHistory[_emotionHistory.length - 2].emotion;
  }

  // Get mood summary
  String getMoodSummary() {
    if (_emotionHistory.isEmpty) return 'No data yet';

    final dominant = dominantEmotion;
    final percentage = getEmotionPercentage(dominant);

    return '${dominant.toString().split('.').last.toUpperCase()} (${percentage.toStringAsFixed(1)}%)';
  }

  // Clear history
  void clearHistory() {
    _emotionHistory.clear();
    _currentEmotion = null;
    notifyListeners();
  }

  // Reset current emotion
  void resetCurrentEmotion() {
    _currentEmotion = null;
    notifyListeners();
  }
}
