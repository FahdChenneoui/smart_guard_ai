import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/face_detection_service.dart';
import '../services/emotion_detection_service.dart';
import '../widgets/camera_preview_widget.dart';
import '../utils/themes.dart';

class EmotionDetectionScreen extends StatefulWidget {
  const EmotionDetectionScreen({super.key});

  @override
  State<EmotionDetectionScreen> createState() => _EmotionDetectionScreenState();
}

class _EmotionDetectionScreenState extends State<EmotionDetectionScreen> {
  late FaceDetectionService _faceDetectionService;
  late EmotionDetectionService _emotionDetectionService;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _faceDetectionService = FaceDetectionService();
    _emotionDetectionService = EmotionDetectionService();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    final success = await _faceDetectionService.initializeCamera();
    if (success) {
      await _faceDetectionService.startDetection();
      _startEmotionAnalysis();
      setState(() {
        _isInitialized = true;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_faceDetectionService.errorMessage ??
                'Failed to initialize camera'),
            backgroundColor: AppTheme.accentColor,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _faceDetectionService.removeListener(_emotionListener);
    _faceDetectionService.dispose();
    super.dispose();
  }

  void _emotionListener() {
    if (_faceDetectionService.detectedFaces.isNotEmpty) {
      final face = _faceDetectionService.detectedFaces.first;
      _emotionDetectionService.analyzeEmotion(face);
    } else {
      _emotionDetectionService.resetCurrentEmotion();
    }
  }

  void _startEmotionAnalysis() {
    _faceDetectionService.addListener(_emotionListener);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _faceDetectionService),
        ChangeNotifierProvider.value(value: _emotionDetectionService),
      ],
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Emotion Detection'),
          actions: [
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                _emotionDetectionService.clearHistory();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('History cleared'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
          ],
        ),
        body: _isInitialized
            ? Consumer2<FaceDetectionService, EmotionDetectionService>(
                builder: (context, faceService, emotionService, _) {
                  return Stack(
                    children: [
                      // Camera Preview
                      CameraPreviewWidget(
                        cameraController: faceService.cameraController,
                        faces: faceService.detectedFaces,
                        showOverlay: false,
                      ),
                      // Current Emotion Overlay
                      if (emotionService.currentEmotion != null)
                        Positioned(
                          top: 20,
                          left: 0,
                          right: 0,
                          child: _buildCurrentEmotionCard(
                              emotionService.currentEmotion!),
                        ),
                      // Bottom Info Panel
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withOpacity(0.9),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildEmotionStats(emotionService),
                              const SizedBox(height: 20),
                              _buildEmotionHistory(emotionService),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              )
            : const Center(
                child: CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                ),
              ),
      ),
    );
  }

  Widget _buildCurrentEmotionCard(EmotionData emotion) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              emotion.emoji,
              style: const TextStyle(fontSize: 60),
            ),
            const SizedBox(height: 10),
            Text(
              emotion.emotionName,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(emotion.confidence * 100).toStringAsFixed(1)}% Confidence',
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.subtextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmotionStats(EmotionDetectionService service) {
    if (service.emotionHistory.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        child: const Text(
          'No emotions detected yet',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Mood Summary',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textColor,
                ),
              ),
              Text(
                '${service.emotionHistory.length} samples',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.subtextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            service.getMoodSummary(),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmotionHistory(EmotionDetectionService service) {
    final emotions = service.getRecentEmotions(10);

    if (emotions.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Emotions',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: emotions.reversed.map((emotion) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _getEmotionColor(emotion.emotion).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _getEmotionColor(emotion.emotion),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      emotion.emoji,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      emotion.emotionName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _getEmotionColor(emotion.emotion),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Color _getEmotionColor(EmotionType emotion) {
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
