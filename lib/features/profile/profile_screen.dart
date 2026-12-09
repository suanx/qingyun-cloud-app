import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qingyun_ui_kit/qingyun_ui_kit.dart';
import '../../core/models/cloud_models.dart';
import '../../core/network/cloud_repository.dart';
import '../../core/router/app_router.dart';
import '../../core/utils/error_reporter.dart';
import '../../widgets/proto_widgets.dart';

/// 04 我的（对齐 screen-mine）。
///
/// 存储 / 分享 / 回收站等数据接入 lanflare；传输任务取本地任务模型。
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final CloudRepository _repo = CloudRepository();

  late final Future<StorageSummary> _summaryFuture = _repo.storageSummary();
  late final Future<int> _shareCountFuture = _repo.shareCount();
  late final Future<int> _trashCountFuture = _repo.trashCount();

  AccountStatus? _status;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final status = await _repo.accountStatus();
      if (!mounted) return;
      setState(() => _status = status);
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'profile_screen#status');
      // 加载失败时保留中性占位，不打断其它真实数据。
    }
  }

  Future<void> _logout() async {
    await _repo.logout();
    if (!mounted) return;
    context.go(AppRouter.login);
  }

  /// 打开会员管理页；返回后刷新账户状态（会员天数可能已变化）。
  Future<void> _openAdminVip() async {
    await context.push<bool>(AppRouter.adminVip);
    // 不依赖返回值：点左上角、系统返回键都刷新，避免会员状态残留旧值。
    await _loadStatus();
  }

  /// 安全中心（两步验证）；返回后刷新账户状态。
  Future<void> _openSecurity() async {
    await context.push<bool>(AppRouter.security);
    if (mounted) await _loadStatus();
  }

  /// 登录设备 / 令牌管理；返回后刷新令牌计数。
  Future<void> _openDevices() async {
    await context.push<bool>(AppRouter.devices);
    if (mounted) await _loadStatus();
  }

  /// 会员横幅「查看」：展示真实账户详情。
  void _showAccountDetail() {
    final status = _status;
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('账户与会员'),
        content: status == null
            ? const Text('账户信息加载中，请稍后重试')
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('账号：${status.username}'),
                  const SizedBox(height: 6),
                  Text('角色：${status.isAdmin ? '管理员' : '普通用户'}'),
                  const SizedBox(height: 6),
                  Text('会员：${status.vipTitle}'),
                  if (status.everVip) ...<Widget>[
                    const SizedBox(height: 6),
                    Text('到期日：${status.vipExpiryLabel}'),
                  ],
                  const SizedBox(height: 6),
                  Text(
                      '存储账号：${status.storageConnected ? '已连接' : '未连接 / 连接异常'}'),
                  const SizedBox(height: 6),
                  Text('文件 ${status.fileCount} · 分享 ${status.shareCount} · '
                      '回收站 ${status.trashCount} · 令牌 ${status.tokenCount}'),
                ],
              ),
        actions: <Widget>[
          if (status?.isAdmin ?? false)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _openAdminVip();
              },
              child: const Text('管理会员'),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: <double>[0, 0.36, 1],
          colors: <Color>[
            Color(0xFFE8F2FC),
            Color(0xFFF4F8FC),
            Color(0xFFF5F7FA)
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          physics: qyProtoScrollPhysics,
          padding: const EdgeInsets.only(top: 18, bottom: 110),
          children: <Widget>[
            _MeHero(
                status: _status,
                onFeedback: () => context.push(AppRouter.help)),
            _VipBanner(status: _status, onTap: _showAccountDetail),
            const SizedBox(height: 14),
            _MeStorageCard(
              future: _summaryFuture,
              onTap: () => context.push(QyRoutes.storage),
            ),
            const SizedBox(height: 14),
            _MeLocalCard(
              onAlbum: () => context.push(QyRoutes.album),
              onFiles: () => context.go(QyRoutes.files),
              onTransfers: () => context.go(QyRoutes.transfers),
            ),
            const SizedBox(height: 14),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.all(Radius.circular(20)),
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                          child: _MeGridItem(
                              icon: Icons.delete_outline_rounded,
                              label: '回收站',
                              value: _countText(_trashCountFuture, suffix: ''),
                              onTap: () => context.push(QyRoutes.trash))),
                      Expanded(
                          child: _MeGridItem(
                              icon: Icons.reply_rounded,
                              label: '我的分享',
                              value:
                                  _countText(_shareCountFuture, suffix: ' 个'),
                              onTap: () => context.push('/my-shares'))),
                      Expanded(
                          child: _MeGridItem(
                              icon: Icons.swap_vert_rounded,
                              label: '传输任务',
                              onTap: () => context.go(QyRoutes.transfers))),
                      Expanded(
                          child: _MeGridItem(
                              icon: Icons.devices_outlined,
                              label: '登录设备',
                              onTap: _openDevices)),
                      Expanded(
                          child: _MeGridItem(
                              icon: Icons.folder_outlined,
                              label: '全部文件',
                              onTap: () => context.go(QyRoutes.files))),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                          child: _MeGridItem(
                              icon: Icons.photo_library_outlined,
                              label: '相册',
                              onTap: () => context.push(QyRoutes.album))),
                      Expanded(
                          child: _MeGridItem(
                              icon: Icons.shield_outlined,
                              label: '安全中心',
                              onTap: _openSecurity)),
                      Expanded(
                          child: _MeGridItem(
                              icon: Icons.help_outline_rounded,
                              label: '帮助反馈',
                              onTap: () => context.push(AppRouter.help))),
                      Expanded(
                          child: _MeGridItem(
                              icon: Icons.settings_outlined,
                              label: '设置',
                              onTap: () => context.push(AppRouter.settings))),
                      Expanded(
                        child: _MeGridItem(
                          icon: Icons.logout_rounded,
                          label: '退出登录',
                          color: QyColors.coral,
                          onTap: _logout,
                        ),
                      ),
                    ],
                  ),
                  if (_status?.isAdmin ?? false) ...<Widget>[
                    const SizedBox(height: 18),
                    TextButton.icon(
                      onPressed: _openAdminVip,
                      icon: const Icon(Icons.admin_panel_settings_outlined,
                          size: 18),
                      label: const Text('会员管理（仅管理员）'),
                    ),
                  ],
                ],
              ),
            ),
            const ProtoFootNote(
              '轻云 · 你的文件，随时在云上',
              padding: EdgeInsets.fromLTRB(0, 22, 0, 10),
            ),
          ],
        ),
      ),
    );
  }

  /// 数值单元：加载中显示占位，失败显示 —。
  Widget _countText(Future<int> future, {required String suffix}) {
    return FutureBuilder<int>(
      future: future,
      builder: (_, snapshot) {
        if (!snapshot.hasData) {
          return const Text('—', style: _cellValueStyle);
        }
        return Text('${snapshot.data}$suffix', style: _cellValueStyle);
      },
    );
  }

  static const TextStyle _cellValueStyle =
      TextStyle(fontSize: 11.5, color: QyColors.muted);
}

class _MeHero extends StatelessWidget {
  const _MeHero({required this.status, required this.onFeedback});

  final AccountStatus? status;
  final VoidCallback onFeedback;

  @override
  Widget build(BuildContext context) {
    final s = status;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 18),
      child: Row(
        children: <Widget>[
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                  colors: <Color>[Color(0xFF4C8DFF), Color(0xFF7FD9CE)]),
            ),
            alignment: Alignment.center,
            child: Text(
              s == null || s.username.isEmpty
                  ? '轻'
                  : String.fromCharCode(s.username.runes.first).toUpperCase(),
              style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        s?.displayName ?? '轻云用户',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A1A)),
                      ),
                    ),
                    const SizedBox(width: 7),
                    _VipTag(label: s?.vipTagLabel ?? '未开通'),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  s == null ? '轻云号：—' : '轻云号：${s.username}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF8A96A7)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: onFeedback,
            icon: const Icon(Icons.edit_outlined, size: 15),
            label: const Text('反馈', style: TextStyle(fontSize: 13)),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF333333),
              backgroundColor: Colors.white,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            ),
          ),
        ],
      ),
    );
  }
}

class _VipTag extends StatelessWidget {
  const _VipTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE9E4F8),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.workspace_premium_outlined,
              size: 12, color: Color(0xFF716489)),
          const SizedBox(width: 3),
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF716489))),
        ],
      ),
    );
  }
}

class _VipBanner extends StatelessWidget {
  const _VipBanner({required this.status, required this.onTap});

  final AccountStatus? status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EBEF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  status?.vipTitle ?? '轻云会员',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A)),
                ),
                const SizedBox(height: 6),
                Text(
                  status?.vipSubtitle ?? '账户状态加载中',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF8A96A7)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          DecoratedBox(
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(22)),
              gradient: LinearGradient(
                  colors: <Color>[Color(0xFF9B8CF5), Color(0xFF7B6BE8)]),
            ),
            child: TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: const StadiumBorder(),
              ),
              child: const Text('查看',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _MeStorageCard extends StatelessWidget {
  const _MeStorageCard({required this.future, required this.onTap});

  final Future<StorageSummary> future;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: FutureBuilder<StorageSummary>(
        future: future,
        builder: (BuildContext context, snapshot) {
          final summary = snapshot.data;
          final double progress = summary == null || summary.totalGb <= 0
              ? 0
              : (summary.usedGb / summary.totalGb).clamp(0.0, 1.0).toDouble();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.cloud_outlined,
                      size: 22, color: Color(0xFF2F8CFF)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('网盘空间',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A1A1A))),
                  ),
                  QyTapScale(
                    onTap: onTap,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          summary == null
                              ? '— / — GB'
                              : '${summary.usedGb.toStringAsFixed(2)} GB / ${summary.totalGb.toStringAsFixed(0)} GB',
                          style: const TextStyle(
                              fontSize: 13, color: Color(0xFF8A96A7)),
                        ),
                        const Icon(Icons.chevron_right_rounded,
                            size: 18, color: Color(0xFFC3CBD9)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: const Color(0xFFEDF2F8),
                  color: const Color(0xFF2F8CFF),
                ),
              ),
              const SizedBox(height: 14),
              const Row(
                children: <Widget>[
                  _MeLegend(label: '文档', color: Color(0xFF2F8CFF)),
                  SizedBox(width: 28),
                  _MeLegend(label: '图片', color: Color(0xFF35C4E8)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MeLegend extends StatelessWidget {
  const _MeLegend({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Text(label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF667085))),
      ],
    );
  }
}

class _MeLocalCard extends StatelessWidget {
  const _MeLocalCard(
      {required this.onAlbum,
      required this.onFiles,
      required this.onTransfers});

  final VoidCallback onAlbum;
  final VoidCallback onFiles;
  final VoidCallback onTransfers;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(Icons.phone_iphone_rounded,
                  size: 22, color: Color(0xFF2F8CFF)),
              SizedBox(width: 8),
              Text('本地文件',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A))),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                  child: _MeGridItem(
                      icon: Icons.folder_rounded,
                      label: '网盘文件',
                      color: const Color(0xFF4AA3FF),
                      onTap: onFiles)),
              Expanded(
                  child: _MeGridItem(
                      icon: Icons.image_rounded,
                      label: '图片',
                      color: const Color(0xFFFFB020),
                      onTap: onAlbum)),
              Expanded(
                  child: _MeGridItem(
                      icon: Icons.play_circle_fill_rounded,
                      label: '视频',
                      color: const Color(0xFF3E9BFF),
                      onTap: onFiles)),
              Expanded(
                  child: _MeGridItem(
                      icon: Icons.description_rounded,
                      label: '文档',
                      color: const Color(0xFF35A7E8),
                      onTap: onFiles)),
              Expanded(
                  child: _MeGridItem(
                      icon: Icons.swap_vert_rounded,
                      label: '传输',
                      color: const Color(0xFF8C7BFF),
                      onTap: onTransfers)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              const Expanded(
                child: Text('自动备份本地文件，释放手机空间',
                    style: TextStyle(fontSize: 13, color: Color(0xFF667085))),
              ),
              TextButton(
                onPressed: onAlbum,
                child: const Text('开启备份',
                    style: TextStyle(fontSize: 13, color: Color(0xFF2F6BFF))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MeGridItem extends StatelessWidget {
  const _MeGridItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.color = const Color(0xFF2B2B2B),
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return QyTapScale(
      onTap: onTap ?? () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Column(
          children: <Widget>[
            Icon(icon, size: 28, color: color),
            const SizedBox(height: 9),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Color(0xFF333333))),
            if (value != null) ...<Widget>[
              const SizedBox(height: 3),
              FittedBox(fit: BoxFit.scaleDown, child: value),
            ],
          ],
        ),
      ),
    );
  }
}
