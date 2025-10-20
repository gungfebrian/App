import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'dart:math' as math;

class CameraScreen extends StatefulWidget {
  final CameraDescription camera;

  const CameraScreen({super.key, required this.camera});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class PosePainter extends CustomPainter {
  final Pose pose;
  final Size imageSize;
  final Size screenSize;
  final CameraLensDirection cameraLensDirection;

  PosePainter({
    required this.pose,
    required this.imageSize,
    required this.screenSize,
    required this.cameraLensDirection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Debug: Draw background indicator
    final debugPaint = Paint()
      ..color = Colors.red.withOpacity(0.3)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width / 2, 50), 20, debugPaint);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..color = Colors.greenAccent;

    final pointPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.blue;

    void drawLine(PoseLandmark? start, PoseLandmark? end, Color color) {
      if (start == null || end == null) return;

      final linePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..color = color;

      final startX = translateX(start.x);
      final startY = translateY(start.y);
      final endX = translateX(end.x);
      final endY = translateY(end.y);

      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), linePaint);

      // Draw debug text
      debugPrint('Drawing line from ($startX, $startY) to ($endX, $endY)');
    }

    void drawPoint(PoseLandmark? landmark, Color color) {
      if (landmark == null) return;

      final pointPaintColored = Paint()
        ..style = PaintingStyle.fill
        ..color = color;

      final x = translateX(landmark.x);
      final y = translateY(landmark.y);

      canvas.drawCircle(Offset(x, y), 12, pointPaintColored);

      // Draw white border
      final borderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = Colors.white;
      canvas.drawCircle(Offset(x, y), 12, borderPaint);

      debugPrint(
        'Drawing point at ($x, $y) with confidence: ${landmark.likelihood}',
      );
    }

    // Draw all landmarks
    final landmarks = pose.landmarks;

    // Left arm - RED
    drawLine(
      landmarks[PoseLandmarkType.leftShoulder],
      landmarks[PoseLandmarkType.leftElbow],
      Colors.red,
    );
    drawLine(
      landmarks[PoseLandmarkType.leftElbow],
      landmarks[PoseLandmarkType.leftWrist],
      Colors.red,
    );

    // Right arm - BLUE
    drawLine(
      landmarks[PoseLandmarkType.rightShoulder],
      landmarks[PoseLandmarkType.rightElbow],
      Colors.blue,
    );
    drawLine(
      landmarks[PoseLandmarkType.rightElbow],
      landmarks[PoseLandmarkType.rightWrist],
      Colors.blue,
    );

    // Shoulders - YELLOW
    drawLine(
      landmarks[PoseLandmarkType.leftShoulder],
      landmarks[PoseLandmarkType.rightShoulder],
      Colors.yellow,
    );

    // Torso - GREEN
    drawLine(
      landmarks[PoseLandmarkType.leftShoulder],
      landmarks[PoseLandmarkType.leftHip],
      Colors.green,
    );
    drawLine(
      landmarks[PoseLandmarkType.rightShoulder],
      landmarks[PoseLandmarkType.rightHip],
      Colors.green,
    );
    drawLine(
      landmarks[PoseLandmarkType.leftHip],
      landmarks[PoseLandmarkType.rightHip],
      Colors.green,
    );

    // Left leg - CYAN
    drawLine(
      landmarks[PoseLandmarkType.leftHip],
      landmarks[PoseLandmarkType.leftKnee],
      Colors.cyan,
    );
    drawLine(
      landmarks[PoseLandmarkType.leftKnee],
      landmarks[PoseLandmarkType.leftAnkle],
      Colors.cyan,
    );

    // Right leg - PURPLE
    drawLine(
      landmarks[PoseLandmarkType.rightHip],
      landmarks[PoseLandmarkType.rightKnee],
      Colors.purple,
    );
    drawLine(
      landmarks[PoseLandmarkType.rightKnee],
      landmarks[PoseLandmarkType.rightAnkle],
      Colors.purple,
    );

    // Draw all points with different colors
    drawPoint(landmarks[PoseLandmarkType.leftShoulder], Colors.red);
    drawPoint(landmarks[PoseLandmarkType.leftElbow], Colors.red);
    drawPoint(landmarks[PoseLandmarkType.leftWrist], Colors.red);

    drawPoint(landmarks[PoseLandmarkType.rightShoulder], Colors.blue);
    drawPoint(landmarks[PoseLandmarkType.rightElbow], Colors.blue);
    drawPoint(landmarks[PoseLandmarkType.rightWrist], Colors.blue);

    drawPoint(landmarks[PoseLandmarkType.leftHip], Colors.green);
    drawPoint(landmarks[PoseLandmarkType.rightHip], Colors.green);

    drawPoint(landmarks[PoseLandmarkType.leftKnee], Colors.cyan);
    drawPoint(landmarks[PoseLandmarkType.leftAnkle], Colors.cyan);

    drawPoint(landmarks[PoseLandmarkType.rightKnee], Colors.purple);
    drawPoint(landmarks[PoseLandmarkType.rightAnkle], Colors.purple);
  }

  double translateX(double x) {
    // Simple direct mapping
    return x * screenSize.width;
  }

  double translateY(double y) {
    // Simple direct mapping
    return y * screenSize.height;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _CameraScreenState extends State<CameraScreen> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  late PoseDetector _poseDetector;
  bool _isProcessing = false;
  int _pullUpCount = 0;
  bool _isInUpPosition = false;
  Pose? _currentPose;
  int _frameCount = 0;
  int _poseDetectedCount = 0;

  // Status gerakan
  String _formFeedback = 'Detecting pose...';
  bool _isProperForm = false;
  double _repQuality = 0.0;

  // Threshold dan konstanta
  static const double _minArmAngle = 60.0;
  static const double _maxShoulderDiff = 0.1;
  static const double _minConfidence = 0.7;
  static const Duration _minRepDuration = Duration(milliseconds: 1500);
  DateTime? _lastRepTime;

  @override
  void initState() {
    super.initState();

    debugPrint('🎬 Initializing Camera Screen');

    // Initialize pose detector
    _poseDetector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.accurate,
      ),
    );

    _controller = CameraController(
      widget.camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );

    _initializeControllerFuture = _controller
        .initialize()
        .then((_) {
          debugPrint('📷 Camera initialized successfully');
          if (mounted) {
            _initializeCamera();
          }
        })
        .catchError((error) {
          debugPrint('❌ Camera initialization error: $error');
        });
  }

  @override
  void dispose() {
    debugPrint('🛑 Disposing camera');
    _disposeCamera();
    _controller.dispose();
    _poseDetector.close();
    super.dispose();
  }

  InputImageRotation _getImageRotation() {
    final sensorOrientation = widget.camera.sensorOrientation;
    debugPrint('📐 Sensor orientation: $sensorOrientation');

    return InputImageRotation.rotation0deg;
  }

  Future<void> _processImage(CameraImage image) async {
    if (_isProcessing) return;
    _isProcessing = true;
    _frameCount++;

    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final Size imageSize = Size(
        image.width.toDouble(),
        image.height.toDouble(),
      );

      if (_frameCount % 30 == 0) {
        debugPrint(
          '📊 Frame $_frameCount - Image size: ${image.width}x${image.height}',
        );
      }

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: imageSize,
          rotation: _getImageRotation(),
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes[0].bytesPerRow,
        ),
      );

      final poses = await _poseDetector.processImage(inputImage);

      if (poses.isNotEmpty) {
        _poseDetectedCount++;
        if (_poseDetectedCount % 10 == 0) {
          debugPrint('✅ Pose detected! Total: $_poseDetectedCount');
          debugPrint('   Landmarks count: ${poses.first.landmarks.length}');
        }

        if (mounted) {
          setState(() {
            _currentPose = poses.first;
            _formFeedback = 'Pose detected!';
          });
          _checkPullUp(poses.first);
        }
      } else {
        if (_frameCount % 30 == 0) {
          debugPrint('⚠️ No pose detected in frame $_frameCount');
        }
        if (mounted) {
          setState(() {
            _formFeedback = 'No person detected';
          });
        }
      }
    } catch (e) {
      debugPrint('❌ Error processing image: $e');
      if (mounted) {
        setState(() {
          _formFeedback = 'Error: $e';
        });
      }
    } finally {
      _isProcessing = false;
    }
  }

  void _initializeCamera() {
    debugPrint('🎥 Starting image stream');
    _controller.startImageStream((CameraImage image) {
      _processImage(image);
    });
  }

  void _disposeCamera() {
    if (_controller.value.isStreamingImages) {
      _controller.stopImageStream();
    }
  }

  void _checkPullUp(Pose pose) {
    final PoseLandmark? leftShoulder =
        pose.landmarks[PoseLandmarkType.leftShoulder];
    final PoseLandmark? leftElbow = pose.landmarks[PoseLandmarkType.leftElbow];
    final PoseLandmark? leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final PoseLandmark? rightShoulder =
        pose.landmarks[PoseLandmarkType.rightShoulder];
    final PoseLandmark? rightElbow =
        pose.landmarks[PoseLandmarkType.rightElbow];
    final PoseLandmark? rightWrist =
        pose.landmarks[PoseLandmarkType.rightWrist];

    if (leftShoulder != null &&
        leftElbow != null &&
        leftWrist != null &&
        rightShoulder != null &&
        rightElbow != null &&
        rightWrist != null) {
      bool isProperForm = _isArmsBent(
        leftShoulder,
        leftElbow,
        leftWrist,
        rightShoulder,
        rightElbow,
        rightWrist,
      );

      double quality = _calculateRepQuality(
        leftShoulder,
        leftElbow,
        leftWrist,
        rightShoulder,
        rightElbow,
        rightWrist,
      );

      setState(() {
        _isProperForm = isProperForm;
        _repQuality = quality;

        if (!isProperForm) {
          if (quality < 0.3) {
            _formFeedback = "Keep your shoulders level and face forward";
          } else if (quality < 0.6) {
            _formFeedback = "Pull up higher, chin over the bar";
          } else {
            _formFeedback = "Almost there! Keep going";
          }
        } else {
          _formFeedback = "Great form!";
        }

        if (isProperForm && !_isInUpPosition) {
          final now = DateTime.now();
          if (_lastRepTime == null ||
              now.difference(_lastRepTime!) >= _minRepDuration) {
            _isInUpPosition = true;
            _pullUpCount++;
            _lastRepTime = now;
            debugPrint('💪 Pull-up counted! Total: $_pullUpCount');
          }
        } else if (!isProperForm && _isInUpPosition) {
          _isInUpPosition = false;
        }
      });
    }
  }

  double _calculateRepQuality(
    PoseLandmark leftShoulder,
    PoseLandmark leftElbow,
    PoseLandmark leftWrist,
    PoseLandmark rightShoulder,
    PoseLandmark rightElbow,
    PoseLandmark rightWrist,
  ) {
    double shoulderStability =
        1.0 -
        (math.min((leftShoulder.y - rightShoulder.y).abs(), _maxShoulderDiff) /
            _maxShoulderDiff);

    double leftHeight = math.max(0, (leftShoulder.y - leftWrist.y));
    double rightHeight = math.max(0, (rightShoulder.y - rightWrist.y));
    double heightQuality = (leftHeight + rightHeight) / 2.0;

    double leftAngle = _calculateAngle(leftShoulder, leftElbow, leftWrist);
    double rightAngle = _calculateAngle(rightShoulder, rightElbow, rightWrist);
    double angleQuality =
        1.0 - (math.min(leftAngle, rightAngle) / _minArmAngle);

    double confidenceQuality =
        math.min(
          math.min(leftShoulder.likelihood, rightShoulder.likelihood),
          math.min(
            math.min(leftElbow.likelihood, rightElbow.likelihood),
            math.min(leftWrist.likelihood, rightWrist.likelihood),
          ),
        ) /
        _minConfidence;

    return (shoulderStability * 0.3 +
            heightQuality * 0.3 +
            angleQuality * 0.2 +
            confidenceQuality * 0.2)
        .clamp(0.0, 1.0);
  }

  bool _isArmsBent(
    PoseLandmark leftShoulder,
    PoseLandmark leftElbow,
    PoseLandmark leftWrist,
    PoseLandmark rightShoulder,
    PoseLandmark rightElbow,
    PoseLandmark rightWrist,
  ) {
    double leftAngle = _calculateAngle(leftShoulder, leftElbow, leftWrist);
    double rightAngle = _calculateAngle(rightShoulder, rightElbow, rightWrist);

    double leftWristY = leftWrist.y;
    double rightWristY = rightWrist.y;
    double leftShoulderY = leftShoulder.y;
    double rightShoulderY = rightShoulder.y;

    bool properArmAngles = leftAngle < 60 && rightAngle < 60;
    bool properHeight =
        (leftWristY <= leftShoulderY && rightWristY <= rightShoulderY);
    bool stablePosition = (leftShoulderY - rightShoulderY).abs() < 0.1;
    bool highConfidence =
        leftShoulder.likelihood > 0.7 &&
        rightShoulder.likelihood > 0.7 &&
        leftElbow.likelihood > 0.7 &&
        rightElbow.likelihood > 0.7 &&
        leftWrist.likelihood > 0.7 &&
        rightWrist.likelihood > 0.7;

    return properArmAngles && properHeight && stablePosition && highConfidence;
  }

  double _calculateAngle(
    PoseLandmark shoulder,
    PoseLandmark elbow,
    PoseLandmark wrist,
  ) {
    double dx1 = shoulder.x - elbow.x;
    double dy1 = shoulder.y - elbow.y;
    double dx2 = wrist.x - elbow.x;
    double dy2 = wrist.y - elbow.y;

    double angle =
        (180 / math.pi) *
        math.acos(
          (dx1 * dx2 + dy1 * dy2) /
              (math.sqrt((dx1 * dx1 + dy1 * dy1) * (dx2 * dx2 + dy2 * dy2))),
        );

    return angle;
  }

  Color _getQualityColor(double quality) {
    if (quality < 0.3) {
      return Colors.red;
    } else if (quality < 0.6) {
      return Colors.orange;
    } else if (quality < 0.8) {
      return Colors.yellow;
    } else {
      return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: <Widget>[
          FutureBuilder<void>(
            future: _initializeControllerFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.done) {
                return SizedBox(
                  width: MediaQuery.of(context).size.width,
                  height: MediaQuery.of(context).size.height,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(_controller),
                      if (_currentPose != null)
                        CustomPaint(
                          size: Size(
                            MediaQuery.of(context).size.width,
                            MediaQuery.of(context).size.height,
                          ),
                          painter: PosePainter(
                            pose: _currentPose!,
                            imageSize: Size(
                              _controller.value.previewSize!.height,
                              _controller.value.previewSize!.width,
                            ),
                            screenSize: Size(
                              MediaQuery.of(context).size.width,
                              MediaQuery.of(context).size.height,
                            ),
                            cameraLensDirection: widget.camera.lensDirection,
                          ),
                        ),
                      // Debug indicator - Red circle should appear if CustomPaint is rendering
                      if (_currentPose != null)
                        Positioned(
                          top: 30,
                          right: 30,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              } else {
                return const Center(child: CircularProgressIndicator());
              }
            },
          ),
          Positioned(
            top: 50,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Pull-ups: $_pullUpCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Frames: $_frameCount | Detected: $_poseDetectedCount',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_formFeedback.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _isProperForm
                          ? Colors.green.withOpacity(0.7)
                          : Colors.orange.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _formFeedback,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  width: 200,
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: Colors.grey.withOpacity(0.3),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: _repQuality,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: _getQualityColor(_repQuality),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1976D2), Colors.black],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 50,
                      vertical: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    'END',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
