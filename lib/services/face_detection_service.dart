import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:ui';

class FaceDetectionService extends ChangeNotifier {
  CameraController? _cameraController;
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true,
      enableLandmarks: true,
      enableTracking: true,
      enableContours: true,
      minFaceSize: 0.1,
    ),
  );

  List<Face> _detectedFaces = [];
  bool _isDetecting = false;
  bool _isCameraInitialized = false;
  String? _errorMessage;
  CameraLensDirection _currentDirection = CameraLensDirection.front;

  // Getters
  CameraController? get cameraController => _cameraController;
  List<Face> get detectedFaces => _detectedFaces;
  bool get isDetecting => _isDetecting;
  bool get isCameraInitialized => _isCameraInitialized;
  String? get errorMessage => _errorMessage;
  CameraLensDirection get currentDirection => _currentDirection;
  int get faceCount => _detectedFaces.length;

  // Initialize camera
  Future<bool> initializeCamera({CameraLensDirection? direction}) async {
    try {
      _errorMessage = null;

      // Request camera permission
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        _errorMessage = 'Camera permission denied';
        notifyListeners();
        return false;
      }

      // Get available cameras
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _errorMessage = 'No cameras found';
        notifyListeners();
        return false;
      }

      // Select camera
      final selectedDirection = direction ?? _currentDirection;
      final camera = cameras.firstWhere(
        (cam) => cam.lensDirection == selectedDirection,
        orElse: () => cameras.first,
      );

      _currentDirection = camera.lensDirection;

      // Initialize camera controller
      _cameraController = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      _isCameraInitialized = true;
      notifyListeners();

      return true;
    } catch (e) {
      _errorMessage = 'Failed to initialize camera: $e';
      _isCameraInitialized = false;
      notifyListeners();
      return false;
    }
  }

  // Start face detection
  Future<void> startDetection() async {
    if (!_isCameraInitialized || _cameraController == null) {
      _errorMessage = 'Camera not initialized';
      notifyListeners();
      return;
    }

    if (_isDetecting) return; // Already detecting

    try {
      _isDetecting = true;
      notifyListeners();

      await _cameraController!.startImageStream((CameraImage image) {
        if (_isDetecting) {
          _processImage(image);
        }
      });
    } catch (e) {
      _errorMessage = 'Failed to start detection: $e';
      _isDetecting = false;
      notifyListeners();
    }
  }

  // Process camera image for face detection
  bool _isProcessing = false;

  void _processImage(CameraImage image) async {
    // Skip if already processing to avoid backlog
    if (_isProcessing) return;

    _isProcessing = true;

    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final double width = image.width.toDouble();
      final double height = image.height.toDouble();
      final Size imageSize = Size(width, height);

      // Fix rotation for Android front camera - try all rotations
      InputImageRotation imageRotation;
      if (_currentDirection == CameraLensDirection.front) {
        // For front camera on Android, try rotation0deg
        imageRotation = InputImageRotation.rotation0deg;
      } else {
        imageRotation = InputImageRotation.rotation90deg;
      }

      final InputImageFormat inputImageFormat = InputImageFormat.nv21;

      final inputImageData = InputImageMetadata(
        size: imageSize,
        rotation: imageRotation,
        format: inputImageFormat,
        bytesPerRow: image.planes[0].bytesPerRow,
      );

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: inputImageData,
      );

      // Detect faces
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.length != _detectedFaces.length) {
        _detectedFaces = faces;
        if (kDebugMode) {
          print('✅ Detected ${faces.length} face(s)');
        }
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error processing image: $e');
      }
    } finally {
      _isProcessing = false;
    }
  }

  // Stop face detection
  Future<void> stopDetection() async {
    if (_isDetecting && _cameraController != null) {
      _isDetecting = false;
      try {
        await _cameraController!.stopImageStream();
      } catch (e) {
        if (kDebugMode) {
          print('Error stopping detection: $e');
        }
      }
      _detectedFaces = [];
      notifyListeners();
    }
  }

  // Switch camera
  Future<bool> switchCamera() async {
    try {
      final newDirection = _currentDirection == CameraLensDirection.front
          ? CameraLensDirection.back
          : CameraLensDirection.front;

      final wasDetecting = _isDetecting;

      await stopDetection();
      await disposeCamera();

      final success = await initializeCamera(direction: newDirection);

      if (success && wasDetecting) {
        await startDetection();
      }

      return success;
    } catch (e) {
      _errorMessage = 'Failed to switch camera: $e';
      notifyListeners();
      return false;
    }
  }

  // Get face info
  Map<String, dynamic> getFaceInfo(Face face) {
    return {
      'boundingBox': face.boundingBox,
      'headEulerAngleY': face.headEulerAngleY, // Head rotation left/right
      'headEulerAngleZ': face.headEulerAngleZ, // Head tilt
      'leftEyeOpenProbability': face.leftEyeOpenProbability,
      'rightEyeOpenProbability': face.rightEyeOpenProbability,
      'smilingProbability': face.smilingProbability,
      'trackingId': face.trackingId,
    };
  }

  // Check if face is looking at camera
  bool isFacingCamera(Face face) {
    final headY = face.headEulerAngleY ?? 0;
    final headZ = face.headEulerAngleZ ?? 0;

    // Face is considered facing camera if head rotation is within ±30 degrees
    return headY.abs() < 30 && headZ.abs() < 30;
  }

  // Check if eyes are open
  bool areEyesOpen(Face face) {
    final leftEye = face.leftEyeOpenProbability ?? 0;
    final rightEye = face.rightEyeOpenProbability ?? 0;

    // Eyes are considered open if probability > 0.5
    return leftEye > 0.5 && rightEye > 0.5;
  }

  // Check if smiling
  bool isSmiling(Face face) {
    final smile = face.smilingProbability ?? 0;
    return smile > 0.7;
  }

  // Dispose camera
  Future<void> disposeCamera() async {
    await stopDetection();
    await _cameraController?.dispose();
    _cameraController = null;
    _isCameraInitialized = false;
    _detectedFaces = [];
    notifyListeners();
  }

  @override
  void dispose() {
    disposeCamera();
    _faceDetector.close();
    super.dispose();
  }
}
