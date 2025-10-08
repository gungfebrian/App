import 'package:flutter/material.dart';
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
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..color = Colors.green;

    void drawLine(PoseLandmark start, PoseLandmark end) {
      if (start.likelihood < 0.5 || end.likelihood < 0.5) return;

      final startX = translateX(start.x, size);
      final startY = translateY(start.y, size);
      final endX = translateX(end.x, size);
      final endY = translateY(end.y, size);

      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), paint);
    }

    // Draw arms
    drawLine(
      pose.landmarks[PoseLandmarkType.leftShoulder]!,
      pose.landmarks[PoseLandmarkType.leftElbow]!,
    );
    drawLine(
      pose.landmarks[PoseLandmarkType.leftElbow]!,
      pose.landmarks[PoseLandmarkType.leftWrist]!,
    );
    drawLine(
      pose.landmarks[PoseLandmarkType.rightShoulder]!,
      pose.landmarks[PoseLandmarkType.rightElbow]!,
    );
    drawLine(
      pose.landmarks[PoseLandmarkType.rightElbow]!,
      pose.landmarks[PoseLandmarkType.rightWrist]!,
    );

    // Draw shoulders
    drawLine(
      pose.landmarks[PoseLandmarkType.leftShoulder]!,
      pose.landmarks[PoseLandmarkType.rightShoulder]!,
    );

    // Draw circles at joints
    final jointPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.blue;

    void drawJoint(PoseLandmark landmark) {
      if (landmark.likelihood < 0.5) return;
      canvas.drawCircle(
        Offset(translateX(landmark.x, size), translateY(landmark.y, size)),
        8,
        jointPaint,
      );
    }

    // Draw joints for arms
    drawJoint(pose.landmarks[PoseLandmarkType.leftShoulder]!);
    drawJoint(pose.landmarks[PoseLandmarkType.leftElbow]!);
    drawJoint(pose.landmarks[PoseLandmarkType.leftWrist]!);
    drawJoint(pose.landmarks[PoseLandmarkType.rightShoulder]!);
    drawJoint(pose.landmarks[PoseLandmarkType.rightElbow]!);
    drawJoint(pose.landmarks[PoseLandmarkType.rightWrist]!);
  }

  double translateX(double x, Size size) {
    return x * size.width;
  }

  double translateY(double y, Size size) {
    return y * size.height;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _CameraScreenState extends State<CameraScreen> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(),
  );
  bool _isProcessing = false;
  int _pullUpCount = 0;
  bool _isInUpPosition = false;
  Pose? _currentPose;

  // Status gerakan
  String _formFeedback = '';
  bool _isProperForm = false;
  double _repQuality = 0.0; // 0.0 to 1.0

  // Threshold dan konstanta
  static const double _minArmAngle = 60.0;
  static const double _maxShoulderDiff = 0.1;
  static const double _minConfidence = 0.7;
  static const Duration _minRepDuration = Duration(
    milliseconds: 1500,
  ); // Minimal durasi satu repetisi
  DateTime? _lastRepTime;

  @override
  void initState() {
    super.initState();
    _controller = CameraController(
      widget.camera,
      ResolutionPreset.high,
      imageFormatGroup: ImageFormatGroup.bgra8888,
    );
    _initializeControllerFuture = _controller.initialize().then((_) {
      if (mounted) {
        _initializeCamera();
      }
    });
  }

  @override
  void dispose() {
    _disposeCamera();
    _controller.dispose();
    _poseDetector.close();
    super.dispose();
  }

  Future<void> _processImage(CameraImage image) async {
    if (_isProcessing) return;
    _isProcessing = true;

    try {
      final Size imageSize = Size(
        image.width.toDouble(),
        image.height.toDouble(),
      );

      final processedImage = InputImage.fromBytes(
        bytes: image.planes[0].bytes,
        metadata: InputImageMetadata(
          size: imageSize,
          rotation: InputImageRotation.rotation0deg,
          format: InputImageFormat.bgra8888,
          bytesPerRow: image.planes[0].bytesPerRow,
        ),
      );

      final poses = await _poseDetector.processImage(processedImage);
      if (poses.isNotEmpty) {
        setState(() {
          _currentPose = poses.first;
        });
        _checkPullUp(poses.first);
      }
    } catch (e) {
      debugPrint('Error processing image: $e');
    } finally {
      _isProcessing = false;
    }
  }

  void _initializeCamera() {
    _controller.startImageStream((CameraImage image) {
      _processImage(image);
    });
  }

  void _disposeCamera() {
    _controller.stopImageStream();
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
      // Check form and get feedback
      bool isProperForm = _isArmsBent(
        leftShoulder,
        leftElbow,
        leftWrist,
        rightShoulder,
        rightElbow,
        rightWrist,
      );

      // Calculate rep quality based on form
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

        // Update feedback message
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

        // Count rep if form is proper and minimum time has passed
        if (isProperForm && !_isInUpPosition) {
          final now = DateTime.now();
          if (_lastRepTime == null ||
              now.difference(_lastRepTime!) >= _minRepDuration) {
            _isInUpPosition = true;
            _pullUpCount++;
            _lastRepTime = now;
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
    // Calculate various quality metrics
    double shoulderStability =
        1.0 -
        (math.min((leftShoulder.y - rightShoulder.y).abs(), _maxShoulderDiff) /
            _maxShoulderDiff);

    // Calculate how high the pull-up is (wrists relative to shoulders)
    double leftHeight = math.max(0, (leftShoulder.y - leftWrist.y));
    double rightHeight = math.max(0, (rightShoulder.y - rightWrist.y));
    double heightQuality = (leftHeight + rightHeight) / 2.0;

    // Calculate arm angles quality
    double leftAngle = _calculateAngle(leftShoulder, leftElbow, leftWrist);
    double rightAngle = _calculateAngle(rightShoulder, rightElbow, rightWrist);
    double angleQuality =
        1.0 - (math.min(leftAngle, rightAngle) / _minArmAngle);

    // Calculate confidence quality
    double confidenceQuality =
        math.min(
          math.min(leftShoulder.likelihood, rightShoulder.likelihood),
          math.min(
            math.min(leftElbow.likelihood, rightElbow.likelihood),
            math.min(leftWrist.likelihood, rightWrist.likelihood),
          ),
        ) /
        _minConfidence;

    // Weighted average of all qualities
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
    // Calculate angles for both arms
    double leftAngle = _calculateAngle(leftShoulder, leftElbow, leftWrist);
    double rightAngle = _calculateAngle(rightShoulder, rightElbow, rightWrist);

    // Calculate vertical positions
    double leftWristY = leftWrist.y;
    double rightWristY = rightWrist.y;
    double leftShoulderY = leftShoulder.y;
    double rightShoulderY = rightShoulder.y;

    // Check arm angles (should be less than 60 degrees for proper pull-up)
    bool properArmAngles = leftAngle < 60 && rightAngle < 60;

    // Check if wrists are above or at shoulder level
    bool properHeight =
        (leftWristY <= leftShoulderY && rightWristY <= rightShoulderY);

    // Check if the movement is stable (shoulders roughly at same height)
    bool stablePosition = (leftShoulderY - rightShoulderY).abs() < 0.1;

    // Check confidence scores for key points
    bool highConfidence =
        leftShoulder.likelihood > 0.7 &&
        rightShoulder.likelihood > 0.7 &&
        leftElbow.likelihood > 0.7 &&
        rightElbow.likelihood > 0.7 &&
        leftWrist.likelihood > 0.7 &&
        rightWrist.likelihood > 0.7;

    // All conditions must be met for a valid pull-up position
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
      body: Stack(
        children: <Widget>[
          FutureBuilder<void>(
            future: _initializeControllerFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.done) {
                return ClipRect(
                  child: SizedBox.fromSize(
                    size: Size(
                      MediaQuery.of(context).size.width,
                      MediaQuery.of(context).size.height,
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: AspectRatio(
                            aspectRatio: 1 / _controller.value.aspectRatio,
                            child: CameraPreview(_controller),
                          ),
                        ),
                        if (_currentPose != null)
                          CustomPaint(
                            size: Size(
                              MediaQuery.of(context).size.width,
                              MediaQuery.of(context).size.height,
                            ),
                            painter: PosePainter(
                              pose: _currentPose!,
                              imageSize: Size(
                                _controller.value.previewSize?.height ?? 0,
                                _controller.value.previewSize?.width ?? 0,
                              ),
                              screenSize: Size(
                                MediaQuery.of(context).size.width,
                                MediaQuery.of(context).size.height,
                              ),
                              cameraLensDirection: widget.camera.lensDirection,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              } else {
                return const Center(child: CircularProgressIndicator());
              }
            },
          ),
          // Pull-up counter and feedback overlay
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
                  child: Text(
                    'Pull-ups: $_pullUpCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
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
