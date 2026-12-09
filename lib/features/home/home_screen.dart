import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qingyun_ui_kit/qingyun_ui_kit.dart';
import '../../core/models/cloud_models.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/cloud_repository.dart';
import '../../core/router/app_router.dart';
import '../../core/utils/error_reporter.dart';
import '../../core/utils/upload_helper.dart';
import '../../widgets/proto_widgets.dart';
import '../../core/config/admin_gate.dart';

/// 01 首页 · 存储概览（对齐 screen-home）。容量与最近文件来自 lanflare。
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CloudRepository _repo = CloudRepository();
  StorageSummary? _summary;
  List<CloudFile> _recent = <CloudFile>[];
  AccountStatus? _status;
  DailyRecall? _recall;
  bool _recallLoading = true;
  bool _recallFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final summary = await _repo.storageSummary();
      if (!mounted) return;
      setState(() => _summary = summary);
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'home_screen#1');
      // 容量加载失败时保持占位展示，不打断首页。
    }
    try {
      final files = await _repo.files();
      if (!mounted) return;
      setState(() => _recent = files.take(6).toList());
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'home_screen#2');
      // 最近文件加载失败时保持空列表。
    }
    try {
      final status = await _repo.accountStatus();
      if (!mounted) return;
      setState(() => _status = status);
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'home_screen#status');
      // 账户信息加载失败时头图保留中性占位。
    }
    try {
      final DailyRecall recall = await _repo.dailyRecall();
      if (!mounted) return;
      setState(() {
        _recall = recall;
        _recallLoading = false;
        _recallFailed = false;
      });
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'home_screen#recall');
      if (!mounted) return;
      setState(() {
        _recallFailed = true;
        _recallLoading = false;
      });
    }
  }

  /// 容量卡「升级」：admin 直达会员管理页，普通用户展示真实会员状态。
  /// 不接支付渠道。
  Future<void> _openMembership() async {
    final status = _status;
    if (status == null) {
      showQyToast(context, '账户状态加载中，请稍后重试', success: false);
      return;
    }
    if (status.isAdmin) {
      await context.push<bool>(AppRouter.adminVip);
      await _load();
    } else {
      showQyToast(context, status.vipSubtitle);
    }
  }

  /// 选择本地文件并上传（自动分块大文件）。
  Future<void> _upload() async {
    try {
      final CloudFile? file = await UploadHelper.pickAndUpload();
      if (file == null || !mounted) return;
      showQyToast(context, '已上传 ${file.name}', success: true);
      await _load();
    } on ApiException catch (e) {
      // 用户在传输页点了「暂停」：请求是主动取消的，不是失败，状态已由
      // 任务模型落地，这里不弹错误 toast。
      if (e.isCancelled || !mounted) return;
      showQyToast(context, '上传失败：${e.message}');
    } catch (e) {
      if (mounted) showQyToast(context, '上传失败：$e');
    }
  }

  /// 新建文件夹（lanflare POST /api/mkdir）。
  Future<void> _createFolder() async {
    final TextEditingController controller = TextEditingController();
    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('新建文件夹'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: '输入文件夹名称'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('创建'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    try {
      await _repo.createFolder(name);
      if (!mounted) return;
      showQyToast(context, '文件夹已创建', success: true);
      await _load();
    } catch (e) {
      if (mounted) showQyToast(context, '创建失败：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: <double>[0, 0.42, 1],
          colors: <Color>[Color(0xFFE8F2FC), Colors.white, Color(0xFFF5F7FA)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _HomeHeader(
              name: _status?.displayName,
              onFiles: () => context.go(QyRoutes.files),
              onSearch: () => context.push(QyRoutes.search),
              onUpload: _upload,
              onCreateFolder: _createFolder,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: qyProtoScrollPhysics,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
                  children: <Widget>[
                    const _HomeCategoryGrid(),
                    const SizedBox(height: 18),
                    _HomeBackupBanner(
                        onTap: () => context.push(QyRoutes.album)),
                    const SizedBox(height: 14),
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _HomeSectionHeader(
                            title: '最近文件',
                            showEye: true,
                            onTap: () => context.go(QyRoutes.files),
                          ),
                          _HomeRecentFiles(
                            files: _recent,
                            onTap: (CloudFile file) =>
                                context.push(QyRoutes.preview, extra: file),
                          ),
                          const _HomeSectionDivider(),
                          _HomeSectionHeader(
                            title: '网盘转存',
                            showEye: true,
                            onTap: () => context.push(AppRouter.myShares),
                          ),
                          _HomeTransferEntry(
                            onScan: () => context.push(AppRouter.scan),
                            onShares: () => context.push(AppRouter.myShares),
                          ),
                          const _HomeSectionDivider(),
                          _HomeStorageSection(
                            summary: _summary,
                            onTap: () => context.push(QyRoutes.storage),
                            onUpgrade: _openMembership,
                          ),
                          const _HomeSectionDivider(),
                          const _HomeSectionHeader(title: '为你推荐'),
                          _MemoryCard(
                            recall: _recall,
                            loading: _recallLoading,
                            failed: _recallFailed,
                            onTap: () => context.push(QyRoutes.album),
                          ),
                          const SizedBox(height: 7),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 容量卡分段进度条：按 `GET /api/storage/summary` 的真实 `by_category`
/// 字节数分配四段（照片 / 视频 / 文档 / 音乐+压缩包），剩余为 track。
///
/// 第 19 步：原型把五段 flex 写死为 36/20/8/4/32，是装饰用的编造占比；
/// 现在与同页容量环、数字、「存储空间」页 2×2 图例共用同一份真实数据。

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.name,
    required this.onFiles,
    required this.onSearch,
    required this.onUpload,
    required this.onCreateFolder,
  });

  final String? name;
  final VoidCallback onFiles;
  final VoidCallback onSearch;
  final VoidCallback onUpload;
  final VoidCallback onCreateFolder;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 8, 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  '轻云网盘',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name ?? '轻云用户',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF8A96A7)),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: '文件列表',
            onPressed: onFiles,
            icon: const Icon(Icons.format_list_bulleted_rounded,
                size: 26, color: Color(0xFF1A1A1A)),
          ),
          IconButton(
            tooltip: '搜索',
            onPressed: onSearch,
            icon: const Icon(Icons.search_rounded,
                size: 27, color: Color(0xFF1A1A1A)),
          ),
          AdminOnly(
            child: PopupMenuButton<String>(
              tooltip: '文件操作',
              icon: const Icon(Icons.add_circle_outline_rounded,
                  size: 25, color: Color(0xFF1A1A1A)),
              onSelected: (String value) {
                if (value == 'upload') {
                  onUpload();
                } else if (value == 'folder') {
                  onCreateFolder();
                }
              },
              itemBuilder: (BuildContext context) =>
                  const <PopupMenuEntry<String>>[
                PopupMenuItem<String>(value: 'upload', child: Text('上传文件')),
                PopupMenuItem<String>(value: 'folder', child: Text('新建文件夹')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeCategoryGrid extends StatelessWidget {
  const _HomeCategoryGrid();

  @override
  Widget build(BuildContext context) {
    void openFiles() => context.go(QyRoutes.files);
    Widget item(String label, IconData icon, Color color, VoidCallback onTap) =>
        Expanded(
            child: _HomeCategoryItem(
                label: label, icon: icon, color: color, onTap: onTap));
    Widget lineItem(String label, QyLineIconKind kind, VoidCallback onTap) =>
        Expanded(
            child: _HomeCategoryItem(label: label, kind: kind, onTap: onTap));
    return Column(
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            item('视频', Icons.videocam_rounded, const Color(0xFF3E9BFF),
                openFiles),
            item('相册', Icons.landscape_rounded, const Color(0xFF4AA3FF),
                () => context.push(QyRoutes.album)),
            item('文档', Icons.description_rounded, const Color(0xFF35A7E8),
                openFiles),
            item('音频', Icons.headphones_rounded, const Color(0xFF3E9BFF),
                openFiles),
            item('压缩包', Icons.folder_zip_rounded, const Color(0xFF2F8CFF),
                openFiles),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (AdminGate.instance.isAdmin)
              lineItem('扫一扫', QyLineIconKind.scan,
                  () => context.push(AppRouter.scan))
            else
              lineItem('存储空间', QyLineIconKind.storage,
                  () => context.push(QyRoutes.storage)),
            lineItem('保险箱', QyLineIconKind.shield,
                () => context.push(AppRouter.security)),
            lineItem('回收站', QyLineIconKind.trash,
                () => context.push(QyRoutes.trash)),
            lineItem('我的分享', QyLineIconKind.share,
                () => context.push(AppRouter.myShares)),
            lineItem('传输', QyLineIconKind.transfer,
                () => context.go(QyRoutes.transfers)),
          ],
        ),
      ],
    );
  }
}

class _HomeCategoryItem extends StatelessWidget {
  const _HomeCategoryItem({
    required this.label,
    this.icon,
    this.color,
    this.kind,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final QyLineIconKind? kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return QyTapScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (kind != null)
              QyLineIcon(kind: kind!, size: 34, color: const Color(0xFF1A1A1A))
            else
              Icon(icon, size: 36, color: color),
            const SizedBox(height: 7),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF333333)),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeBackupBanner extends StatelessWidget {
  const _HomeBackupBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF4FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.photo_library_rounded,
                size: 28, color: Color(0xFF4AA3FF)),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '自动备份手机相册',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A)),
                ),
                SizedBox(height: 5),
                Text(
                  '原画备份 · 加密存储',
                  maxLines: 1,
                  style: TextStyle(fontSize: 11.5, color: Color(0xFF9AA5B4)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF2F6BFF),
              backgroundColor: const Color(0xFFE3EEFF),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('安全开启',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          const Icon(Icons.chevron_right_rounded,
              size: 20, color: Color(0xFFC3CBD9)),
        ],
      ),
    );
  }
}

class _HomeSectionHeader extends StatelessWidget {
  const _HomeSectionHeader(
      {required this.title, this.showEye = false, this.onTap});

  final String title;
  final bool showEye;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 6),
      child: Row(
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A)),
          ),
          if (showEye) ...<Widget>[
            const SizedBox(width: 8),
            const Icon(Icons.visibility_outlined,
                size: 18, color: Color(0xFF9AA5B4)),
          ],
          const Spacer(),
          if (onTap != null)
            IconButton(
              tooltip: '查看全部$title',
              onPressed: onTap,
              icon: const Icon(Icons.chevron_right_rounded,
                  color: Color(0xFF9AA5B4)),
            )
          else
            const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _HomeSectionDivider extends StatelessWidget {
  const _HomeSectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Divider(height: 21, thickness: 1, color: Color(0xFFF1F4F8)),
    );
  }
}

class _HomeRecentFiles extends StatelessWidget {
  const _HomeRecentFiles({required this.files, required this.onTap});

  final List<CloudFile> files;
  final ValueChanged<CloudFile> onTap;

  static const Map<FileCategory, IconData> _icons = <FileCategory, IconData>{
    FileCategory.image: Icons.image_rounded,
    FileCategory.doc: Icons.description_rounded,
    FileCategory.video: Icons.movie_rounded,
    FileCategory.music: Icons.library_music_rounded,
    FileCategory.zip: Icons.folder_zip_rounded,
    FileCategory.other: Icons.insert_drive_file_rounded,
    FileCategory.all: Icons.insert_drive_file_rounded,
  };

  static const List<List<Color>> _palette = <List<Color>>[
    <Color>[Color(0xFF7BAAF5), Color(0xFFBAD9FC)],
    <Color>[Color(0xFF65BFAF), Color(0xFFA9E1D6)],
    <Color>[Color(0xFFE8B45D), Color(0xFFF7D99F)],
    <Color>[Color(0xFF9B8BE2), Color(0xFFD1C8F4)],
  ];

  @override
  Widget build(BuildContext context) {
    if (files.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 26),
        child: Column(
          children: <Widget>[
            Icon(Icons.cloud_rounded, size: 88, color: Color(0xFFE7EFF8)),
            SizedBox(height: 8),
            Text('暂无文件',
                style: TextStyle(fontSize: 14, color: Color(0xFF9AA5B4))),
          ],
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 6, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (int i = 0; i < files.length; i++)
            _FileCard(
              colors: _palette[i % _palette.length],
              icon:
                  _icons[files[i].category] ?? Icons.insert_drive_file_rounded,
              name: files[i].name,
              meta: <String>[
                if (files[i].updatedLabel.isNotEmpty) files[i].updatedLabel,
                if (files[i].sizeLabel.isNotEmpty) files[i].sizeLabel,
              ].join(' · '),
              onTap: () => onTap(files[i]),
            ),
        ],
      ),
    );
  }
}

class _HomeTransferEntry extends StatelessWidget {
  const _HomeTransferEntry({required this.onScan, required this.onShares});

  final VoidCallback onScan;
  final VoidCallback onShares;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
      child: Row(
        children: <Widget>[
          _HomeChip(label: '扫码转存', active: true, onTap: onScan),
          const SizedBox(width: 10),
          _HomeChip(label: '我的分享', active: false, onTap: onShares),
          const SizedBox(width: 10),
          _HomeChip(label: '转存记录', active: false, onTap: onShares),
        ],
      ),
    );
  }
}

class _HomeChip extends StatelessWidget {
  const _HomeChip(
      {required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return QyTapScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFE3EEFF) : const Color(0xFFF2F4F7),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            color: active ? QyColors.primary : const Color(0xFF667085),
          ),
        ),
      ),
    );
  }
}

class _HomeStorageSection extends StatelessWidget {
  const _HomeStorageSection({
    required this.summary,
    required this.onTap,
    required this.onUpgrade,
  });

  final StorageSummary? summary;
  final VoidCallback onTap;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final StorageSummary? data = summary;
    final String used = data == null ? '—' : data.usedGb.toStringAsFixed(1);
    final String total = data == null ? '—' : data.totalGb.toStringAsFixed(0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: QyTapScale(
                  onTap: onTap,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Row(
                        children: <Widget>[
                          Text(
                            '存储空间',
                            style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A1A)),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded,
                              size: 20, color: Color(0xFF9AA5B4)),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '$used GB / $total GB',
                        style: const TextStyle(
                            fontSize: 13, color: Color(0xFF909BAC)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _UpgradeButton(label: '升级', onTap: onUpgrade),
            ],
          ),
          const SizedBox(height: 12),
          _StorageBar(summary: data),
        ],
      ),
    );
  }
}

/// 未取到数据时整条中性灰，**不编造任何占比**。
class _StorageBar extends StatelessWidget {
  const _StorageBar({this.summary});

  final StorageSummary? summary;

  static const double _gb = 1024 * 1024 * 1024;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(2)),
      child: SizedBox(
        height: 4,
        child: Row(children: _segments(summary)),
      ),
    );
  }

  static List<Widget> _segments(StorageSummary? data) {
    final List<Color> colors = <Color>[
      const Color(0xFF4C8DFF), // 照片
      QyColors.mint, // 视频
      QyColors.amber, // 文档
      const Color(0xFFA78BFF), // 音乐 / 压缩包
    ];
    if (data == null || data.totalGb <= 0) {
      // 加载中 / 失败：整条中性 track，与容量环 ratio=0 的表现一致。
      return <Widget>[
        const Expanded(child: ColoredBox(color: QyColors.track)),
      ];
    }
    final StorageCategoryStats c = data.byCategory;
    final int totalBytes = (data.totalGb * _gb).round();
    final List<int> bytes = <int>[
      c.image,
      c.video,
      c.doc,
      c.music + c.archive,
    ];
    final List<Widget> out = <Widget>[];
    int used = 0;
    for (int i = 0; i < bytes.length; i++) {
      final int b = bytes[i];
      if (b <= 0) continue; // 该分类为空就不画这一段，不编造 1% 假占比
      final int w = math.max(1, (b * 1000) ~/ totalBytes);
      out.add(Expanded(flex: w, child: ColoredBox(color: colors[i])));
      used += w;
    }
    // 剩余段至少留 1 份权重，保证 track 可见；超过 1000 时按相对权重分配。
    out.add(Expanded(
      flex: math.max(1, 1000 - used),
      child: const ColoredBox(color: QyColors.track),
    ));
    return out;
  }
}

/// 原型通用「升级 / 会员入口」渐变胶囊。
class _UpgradeButton extends StatelessWidget {
  const _UpgradeButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return QyTapScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          gradient: LinearGradient(
            begin: Alignment(-0.7, -0.7),
            end: Alignment(0.7, 0.7),
            colors: <Color>[Color(0xFF3C7CFF), Color(0xFF6FA8FF)],
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
                color: Color(0x472F6BFF), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: QyColors.onDark),
        ),
      ),
    );
  }
}

class _FileCard extends StatelessWidget {
  const _FileCard({
    required this.colors,
    required this.icon,
    required this.name,
    required this.meta,
    required this.onTap,
  });

  final List<Color> colors;
  final IconData icon;
  final String name;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: QyTapScale(
        onTap: onTap,
        child: Container(
          width: 126,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: QyColors.surface,
            borderRadius: const BorderRadius.all(Radius.circular(16)),
            border: Border.all(color: const Color(0xFFF3F6FC)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                height: 74,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(Radius.circular(11)),
                  gradient: LinearGradient(
                    begin: const Alignment(-0.77, -0.64),
                    end: const Alignment(0.77, 0.64),
                    colors: colors,
                  ),
                ),
                child: Center(
                  child: Icon(icon, size: 30, color: const Color(0xEBFFFFFF)),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: QyColors.ink),
              ),
              const SizedBox(height: 3),
              // 106px 内容宽里放中文 + 数字 + 单位，真机字体略宽时会折行；
              // 用 scaleDown 保持单行完整显示（原型 .f-meta 亦为单行）。
              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    meta,
                    maxLines: 1,
                    style: const TextStyle(fontSize: 10, color: QyColors.muted),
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

/// 为你推荐 · 相册回忆渐变卡。
///
/// 内容全部来自 `GET /api/recall/daily` 的真实聚合（往年今日 / 照片最多的一天），
/// 缩略图是后端签发的本人真实图片预览。加载中、失败、无数据均用中性文案，
/// 已改用真实数据，不再保留占位提示或任何编造数值 / 地点描述。
class _MemoryCard extends StatelessWidget {
  const _MemoryCard({
    required this.onTap,
    required this.recall,
    required this.loading,
    required this.failed,
  });

  final VoidCallback onTap;
  final DailyRecall? recall;
  final bool loading;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final DailyRecall? data = recall;
    final bool hasData = !loading && !failed && data != null && data.hasMemory;

    final String tag;
    final String headline;
    final String subtitle;
    if (loading) {
      tag = '相册回忆';
      headline = '正在整理回忆…';
      subtitle = '正在读取云端照片';
    } else if (failed) {
      tag = '相册回忆';
      headline = '回忆暂时无法加载';
      subtitle = '请稍后重新进入首页重试';
    } else if (!hasData) {
      tag = '相册回忆';
      headline = '暂无推荐内容';
      subtitle = '上传照片后会在这里生成回忆';
    } else {
      tag = data.tag;
      headline = data.title.isEmpty ? data.date : data.title;
      subtitle = data.subtitle;
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: QyTapScale(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-0.82, -0.57),
                end: Alignment(0.82, 0.57),
                stops: <double>[0, 0.46, 1],
                colors: <Color>[
                  QyColors.primary,
                  Color(0xFF4E8BFF),
                  Color(0xFF37C9B4)
                ],
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                    color: Color(0x8C2F6BFF),
                    blurRadius: 30,
                    offset: Offset(0, 14),
                    spreadRadius: -12),
              ],
            ),
            child: Stack(
              children: <Widget>[
                Positioned(
                  right: -30,
                  bottom: -46,
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: const BoxDecoration(
                      color: Color(0x21FFFFFF),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                // 文字区是非 positioned 子项，决定 Stack 高度；右侧留白给缩略图。
                Padding(
                  padding: EdgeInsets.only(right: hasData ? 96 : 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        tag,
                        style: const TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.4,
                          color: Color(0xCCFFFFFF),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        headline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: QyColors.onDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xD1FFFFFF),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: const BoxDecoration(
                          color: Color(0x33FFFFFF),
                          borderRadius: BorderRadius.all(Radius.circular(20)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text('去看看',
                                style: TextStyle(
                                    fontSize: 12, color: QyColors.onDark)),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward,
                                size: 15, color: QyColors.onDark),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasData && data.photos.isNotEmpty)
                  Positioned(
                    right: 0,
                    top: 2,
                    child: _RecallThumbs(photos: data.photos),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 右上角叠放的真实照片缩略图（最多 3 张）。
///
/// URL 由后端用 `/api/preview/url` 同款 HMAC 签发，15 分钟有效；
/// 过期或 VPS 暂时取不到直链时，errorBuilder 退回半透明色块，
/// 文字区仍是真实数据，不会显示假图片或假数值。
class _RecallThumbs extends StatelessWidget {
  const _RecallThumbs({required this.photos});

  final List<RecallPhoto> photos;

  @override
  Widget build(BuildContext context) {
    final int count = photos.length > 3 ? 3 : photos.length;
    return SizedBox(
      width: 88,
      height: 64,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          for (int i = 0; i < count; i++)
            Positioned(
              left: i * 24.0,
              top: 3.0 + (i % 2) * 3,
              child: Transform.rotate(
                angle: (i - 1) * 0.10,
                child: Container(
                  width: 40,
                  height: 54,
                  decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: const BorderRadius.all(Radius.circular(7)),
                    border:
                        Border.all(color: const Color(0xE6FFFFFF), width: 1.5),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: photos[i].hasPreview
                      ? Image.network(
                          photos[i].previewUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const _ThumbFallback(),
                        )
                      : const _ThumbFallback(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0x66FFFFFF), Color(0x22FFFFFF)],
        ),
      ),
      child: const Center(
        child: Icon(Icons.image_outlined, size: 16, color: Color(0xCCFFFFFF)),
      ),
    );
  }
}
