import 'dart:math';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import '../utils/themes.dart';

class CameraPreviewWidget extends StatelessWidget {
  final CameraController? cameraController;
  final List<Face> faces;
  final bool showOverlay;

  const CameraPreviewWidget({
    super.key,
    required this.cameraController,
    required this.faces,
    this.showOverlay = true,
  });

  @override
  Widget build(BuildContext context) {
    if (cameraController == null || !cameraController!.value.isInitialized) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
          ),
        ),
      );
    }

    final size = MediaQuery.of(context).size;
    final scale = size.aspectRatio * cameraController!.value.aspectRatio;

    return ClipRect(
      child: Transform.scale(
        scale: scale,
        child: Center(
          child: Stack(
            fit: StackFit.expand,
            children: [
              CameraPreview(cameraController!),
              if (showOverlay && faces.isNotEmpty)
                CustomPaint(
                  painter: FaceDetectorPainter(
                    faces: faces,
                    imageSize: Size(
                      cameraController!.value.previewSize!.height,
                      cameraController!.value.previewSize!.width,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class FaceDetectorPainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;

  FaceDetectorPainter({
    required this.faces,
    required this.imageSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = AppTheme.primaryColor;

    final Paint fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = AppTheme.primaryColor.withOpacity(0.2);

    for (final Face face in faces) {
      final rect = _scaleRect(
        rect: face.boundingBox,
        imageSize: imageSize,
        widgetSize: size,
      );

      // Draw rectangle around face
      canvas.drawRect(rect, paint);
      canvas.drawRect(rect, fillPaint);

      // Draw face landmarks
      _drawLandmarks(canvas, face, size);

      // Draw face info
      _drawFaceInfo(canvas, face, rect);
    }
  }

  void _drawLandmarks(Canvas canvas, Face face, Size size) {
    final Paint landmarkPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = AppTheme.secondaryColor;

    void drawLandmark(FaceLandmarkType type) {
      final landmark = face.landmarks[type];
      if (landmark != null) {
        final point = _scalePoint(
          point: landmark.position,
          imageSize: imageSize,
          widgetSize: size,
        );
        canvas.drawCircle(point, 4, landmarkPaint);
      }
    }

    drawLandmark(FaceLandmarkType.leftEye);
    drawLandmark(FaceLandmarkType.rightEye);
    drawLandmark(FaceLandmarkType.noseBase);
    drawLandmark(FaceLandmarkType.leftMouth);
    drawLandmark(FaceLandmarkType.rightMouth);
  }

  void _drawFaceInfo(Canvas canvas, Face face, Rect rect) {
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    // Get face probabilities
    final smile = (face.smilingProbability ?? 0) * 100;
    final leftEye = (face.leftEyeOpenProbability ?? 0) * 100;
    final rightEye = (face.rightEyeOpenProbability ?? 0) * 100;

    final info = 'Smile: ${smile.toStringAsFixed(0)}%\n'
        'Eyes: ${((leftEye + rightEye) / 2).toStringAsFixed(0)}%';

    textPainter.text = TextSpan(
      text: info,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.bold,
        backgroundColor: Colors.black87,
      ),
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(rect.left + 5, rect.top - 35),
    );
  }

  Rect _scaleRect({
    required Rect rect,
    required Size imageSize,
    required Size widgetSize,
  }) {
    final scaleX = widgetSize.width / imageSize.width;
    final scaleY = widgetSize.height / imageSize.height;

    return Rect.fromLTRB(
      rect.left * scaleX,
      rect.top * scaleY,
      rect.right * scaleX,
      rect.bottom * scaleY,
    );
  }

  Offset _scalePoint({
    required Point<int> point,
    required Size imageSize,
    required Size widgetSize,
  }) {
    final scaleX = widgetSize.width / imageSize.width;
    final scaleY = widgetSize.height / imageSize.height;

    return Offset(
      point.x.toDouble() * scaleX,
      point.y.toDouble() * scaleY,
    );
  }

  @override
  bool shouldRepaint(FaceDetectorPainter oldDelegate) {
    return oldDelegate.faces != faces;
  }
}
