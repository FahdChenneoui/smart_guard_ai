import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:provider/provider.dart';
import '../services/face_detection_service.dart';
import '../widgets/camera_preview_widget.dart';
import '../utils/themes.dart';

class FaceAuthScreen extends StatefulWidget {
  const FaceAuthScreen({super.key});

  @override
  State<FaceAuthScreen> createState() => _FaceAuthScreenState();
}

class _FaceAuthScreenState extends State<FaceAuthScreen> {
  late FaceDetectionService _faceDetectionService;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _faceDetectionService = FaceDetectionService();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    final success = await _faceDetectionService.initializeCamera();
    if (success) {
      await _faceDetectionService.startDetection();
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
    _faceDetectionService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _faceDetectionService,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Face Detection'),
          actions: [
            Consumer<FaceDetectionService>(
              builder: (context, service, _) {
                return IconButton(
                  icon: Icon(
                    service.currentDirection == CameraLensDirection.front
                        ? Icons.camera_front
                        : Icons.camera_rear,
                  ),
                  onPressed: () async {
                    await service.switchCamera();
                  },
                );
              },
            ),
          ],
        ),
        body: _isInitialized
            ? Consumer<FaceDetectionService>(
                builder: (context, service, _) {
                  return Stack(
                    children: [
                      // Camera Preview
                      CameraPreviewWidget(
                        cameraController: service.cameraController,
                        faces: service.detectedFaces,
                        showOverlay: true,
                      ),
                      // Info Overlay
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withOpacity(0.8),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildInfoCard(service),
                              const SizedBox(height: 20),
                              if (service.detectedFaces.isNotEmpty)
                                _buildFaceDetails(service.detectedFaces.first),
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

  Widget _buildInfoCard(FaceDetectionService service) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildInfoItem(
            Icons.face,
            'Faces',
            '${service.faceCount}',
            service.faceCount > 0
                ? AppTheme.secondaryColor
                : AppTheme.accentColor,
          ),
          _buildInfoItem(
            Icons.visibility,
            'Detecting',
            service.isDetecting ? 'Active' : 'Paused',
            service.isDetecting ? AppTheme.secondaryColor : Colors.grey,
          ),
          _buildInfoItem(
            Icons.camera_alt,
            'Camera',
            service.currentDirection == CameraLensDirection.front
                ? 'Front'
                : 'Back',
            AppTheme.primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(
      IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.subtextColor,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildFaceDetails(Face face) {
    final faceInfo = _faceDetectionService.getFaceInfo(face);
    final isFacing = _faceDetectionService.isFacingCamera(face);
    final eyesOpen = _faceDetectionService.areEyesOpen(face);
    final smiling = _faceDetectionService.isSmiling(face);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Face Analysis',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 12),
          _buildDetailRow(
              'Facing Camera', isFacing ? '✓ Yes' : '✗ No', isFacing),
          _buildDetailRow('Eyes Open', eyesOpen ? '✓ Yes' : '✗ No', eyesOpen),
          _buildDetailRow('Smiling', smiling ? '✓ Yes' : '✗ No', smiling),
          if (faceInfo['smilingProbability'] != null)
            _buildDetailRow(
              'Smile Confidence',
              '${(faceInfo['smilingProbability'] * 100).toStringAsFixed(0)}%',
              true,
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, bool isPositive) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.subtextColor,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color:
                  isPositive ? AppTheme.secondaryColor : AppTheme.accentColor,
            ),
          ),
        ],
      ),
    );
  }
}
