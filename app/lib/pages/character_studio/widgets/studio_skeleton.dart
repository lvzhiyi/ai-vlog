part of '../view.dart';

class _StudioSkeleton extends StatelessWidget {
  const _StudioSkeleton();

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return AppSkeleton(
      label: '正在读取角色档案',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: _inset,
            child: Column(
              children: [
                const Bone(width: 50, height: 50, uniRadius: 25),
                const SizedBox(height: 8),
                SizedBox(
                  height: scaler.scale(18),
                  child: const Center(
                    child: Bone(width: 100, height: 10, uniRadius: 5),
                  ),
                ),
                SizedBox(
                  height: scaler.scale(20),
                  child: const Center(
                    child: Bone(width: 196, height: 10, uniRadius: 5),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: scaler.scale(54),
                  child: Center(
                    child: Bone(
                      width: scaler.scale(148),
                      height: scaler.scale(38),
                      uniRadius: 10,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white70,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Bone(width: 6, height: 6, uniRadius: 3),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Bone(
                              width: double.infinity,
                              height: 9,
                              uniRadius: 5,
                            ),
                            SizedBox(height: scaler.scale(8)),
                            const FractionallySizedBox(
                              widthFactor: .64,
                              child: Bone(height: 9, uniRadius: 5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _StudioActionGrid(
                  children: List.generate(
                    4,
                    (_) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        children: [
                          const Bone(width: 18, height: 18, uniRadius: 6),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: scaler.scale(17),
                            child: const Center(
                              child: Bone(width: 46, height: 9, uniRadius: 5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Expanded(child: Bone(height: 48, uniRadius: 24)),
                    SizedBox(width: 10),
                    Expanded(child: Bone(height: 48, uniRadius: 24)),
                  ],
                ),
              ],
            ),
          ),
          const _SectionHeading('今日档案', ''),
          SizedBox(
            height: 153 + scaler.scale(38),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, _) => Container(
                width: 214,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white70,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Bone(width: double.infinity, height: 102),
                    Padding(
                      padding: EdgeInsets.fromLTRB(12, 8, 12, 6),
                      child: Row(
                        children: [
                          Bone(width: 22, height: 22, uniRadius: 11),
                          SizedBox(width: 6),
                          Bone(width: 84, height: 12, uniRadius: 6),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Bone(width: 156, height: 9, uniRadius: 5),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const _SectionHeading('待续线索', ''),
          Padding(
            padding: _inset,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white54,
                borderRadius: BorderRadius.circular(28),
              ),
              child: FractionallySizedBox(
                widthFactor: .7,
                child: Center(
                  child: Bone(
                    width: 228,
                    height: math.max(204, 120 + scaler.scale(84)),
                    uniRadius: 22,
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
