import 'package:flutter/material.dart';
import '../services/emotion_detection_service.dart';
import '../utils/themes.dart';

class EmotionChartWidget extends StatelessWidget {
  final EmotionDetectionService emotionService;

  const EmotionChartWidget({
    super.key,
    required this.emotionService,
  });

  @override
  Widget build(BuildContext context) {
    final counts = emotionService.emotionCounts;
    final total = emotionService.emotionHistory.length;

    if (total == 0) {
      return const Center(
        child: Text(
          'No emotion data yet',
          style: TextStyle(color: AppTheme.subtextColor),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Emotion Statistics',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 20),
          ...EmotionType.values
              .where((type) => type != EmotionType.unknown)
              .map((emotion) {
            final count = counts[emotion] ?? 0;
            final percentage = total > 0 ? (count / total) * 100 : 0.0;

            return _buildEmotionBar(
              emotion: emotion,
              count: count,
              percentage: percentage,
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildEmotionBar({
    required EmotionType emotion,
    required int count,
    required double percentage,
  }) {
    final emoji = _getEmoji(emotion);
    final color = _getColor(emotion);
    final name = emotion.toString().split('.').last;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textColor,
                  ),
                ),
              ),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percentage / 100,
              minHeight: 8,
              backgroundColor: color.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  String _getEmoji(EmotionType emotion) {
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

  Color _getColor(EmotionType emotion) {
    switch (emotion) {
      case EmotionType.happy:
        return Colors.green;
      case EmotionType.sad:
        return Colors.blue;
      case EmotionType.angry:
        return Colors.red;
      case EmotionType.surprised:
        return Colors.orange;
      case EmotionType.neutral:
        return Colors.grey;
      case EmotionType.unknown:
        return Colors.blueGrey;
    }
  }
}
