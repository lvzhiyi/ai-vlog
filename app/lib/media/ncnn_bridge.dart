/// 端侧免费推理层（Tencent/ncnn C++ FFI）预留桥接契约。
///
/// 职责对齐 `docs/project_plan.md` 3.1 节：
/// - 人脸关键点与活体/合规预检
/// - 相册上传衣物与宠物主体抠图提取
/// - 端侧手机真实感微颗粒/广角畸变/音频 VAD 裁剪后处理
class FaceReadinessResult {
  final bool hasSingleFace;
  final double sharpnessScore;
  final String hint;

  const FaceReadinessResult({
    required this.hasSingleFace,
    required this.sharpnessScore,
    required this.hint,
  });
}

abstract interface class LocalNcnnEdgeEngine {
  Future<FaceReadinessResult> checkFaceReadiness(String imagePath);

  Future<String> extractWardrobeForeground(String imagePath);

  Future<String> applyPhoneGrainFilter(String videoPath);
}

class NoopNcnnEdgeEngine implements LocalNcnnEdgeEngine {
  const NoopNcnnEdgeEngine();

  @override
  Future<FaceReadinessResult> checkFaceReadiness(String imagePath) async {
    return const FaceReadinessResult(
      hasSingleFace: true,
      sharpnessScore: 0.92,
      hint: 'MVP 占位：端侧 ncnn 人脸关键点检查已就绪',
    );
  }

  @override
  Future<String> extractWardrobeForeground(String imagePath) async => imagePath;

  @override
  Future<String> applyPhoneGrainFilter(String videoPath) async => videoPath;
}
