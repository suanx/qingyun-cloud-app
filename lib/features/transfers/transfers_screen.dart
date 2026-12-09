import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qingyun_ui_kit/qingyun_ui_kit.dart';
import '../../core/models/cloud_models.dart';
import '../../core/models/transfer_store.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/utils/error_reporter.dart';
import '../../core/utils/upload_helper.dart';
import '../../widgets/proto_widgets.dart';

/// 03 传输中心（对齐 screen-transfer）。任务来自 App 本地传输记录
/// （[LocalTransferStore]），上传/下载操作实时驱动进度。
class TransfersScreen extends StatefulWidget {
  const TransfersScreen({super.key});

  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
  int _chip = 0;

  Future<void> _upload() async {
    try {
      final file = await UploadHelper.pickAndUpload();
      if (file == null || !mounted) return;
      showQyToast(context, '已上传 ${file.name}', success: true);
    } on ApiException catch (e) {
      if (e.isCancelled || !mounted) return;
      showQyToast(context, '上传失败：${e.message}', success: false);
    } catch (e, stack) {
      ErrorReporter.report(e, stack, context: 'transfers_screen#upload');
      if (mounted) showQyToast(context, '上传失败：$e', success: false);
    }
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
        child: ListenableBuilder(
          listenable: LocalTransferStore.instance,
          builder: (BuildContext context, _) {
            final store = LocalTransferStore.instance;
            final running = store.running;
            final paused = store.paused;
            final done = store.done;
            final failed = store.failed;
            final active = <TransferTask>[...running, ...paused];
            final visible = <List<TransferTask>>[active, done, failed][_chip];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          '传输',
                          style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A1A)),
                        ),
                      ),
                      IconButton(
                        tooltip: '设置',
                        onPressed: () => context.push(AppRouter.settings),
                        icon: const Icon(Icons.settings_outlined,
                            size: 26, color: Color(0xFF1A1A1A)),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: <Widget>[
                      for (int i = 0; i < 3; i++)
                        Expanded(
                          child: _TransferUnderlineTab(
                            label: const <String>['上传/备份', '下载', '云添加'][i],
                            selected: _chip == i,
                            onTap: () => setState(() => _chip = i),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    physics: qyProtoScrollPhysics,
                    padding: const EdgeInsets.fromLTRB(0, 16, 0, 110),
                    children: <Widget>[
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.all(Radius.circular(18)),
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF4FF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.photo_library_rounded,
                                  size: 26, color: Color(0xFF4AA3FF)),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text('自动备份手机相册',
                                      style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF1A1A1A))),
                                  SizedBox(height: 4),
                                  Text('原画备份·加密存储·释放空间',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF9AA5B4))),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.push(QyRoutes.album),
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF2F6BFF),
                                backgroundColor: const Color(0xFFE3EEFF),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              child: const Text('安全开启',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        padding: const EdgeInsets.all(18),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.all(Radius.circular(20)),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    running.isNotEmpty
                                        ? '${running.length} 个任务进行中'
                                        : paused.isNotEmpty
                                            ? '${paused.length} 个任务已暂停'
                                            : '暂无进行中的任务',
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1A1A1A)),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    paused.isNotEmpty
                                        ? '暂停已取消请求，继续将重新传输'
                                        : '上传文件到轻云，实时查看进度',
                                    style: const TextStyle(
                                        fontSize: 12, color: Color(0xFF9AA5B4)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            DecoratedBox(
                              decoration: const BoxDecoration(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(22)),
                                gradient: LinearGradient(colors: <Color>[
                                  Color(0xFF9B8CF5),
                                  Color(0xFF7B6BE8)
                                ]),
                              ),
                              child: TextButton(
                                onPressed: _upload,
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 18, vertical: 10),
                                  shape: const StadiumBorder(),
                                ),
                                child: const Text('上传文件',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (running.isNotEmpty)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 16, top: 6),
                            child: TextButton(
                              onPressed: () {
                                for (final task in running) {
                                  store.pause(task.id);
                                }
                                showQyToast(context, '已暂停全部任务（请求已取消，继续将重新开始）');
                              },
                              child: const Text('全部暂停'),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                        child: Row(
                          children: <Widget>[
                            for (int i = 0; i < 3; i++) ...<Widget>[
                              if (i > 0) const SizedBox(width: 10),
                              ProtoChip(
                                label: i == 2 && failed.isNotEmpty
                                    ? '失败 ${failed.length}'
                                    : const <String>['进行中', '已完成', '失败'][i],
                                active: _chip == i,
                                onTap: () => setState(() => _chip = i),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (visible.isEmpty)
                        _TransferCloudEmpty(
                          description: _chip == 0
                              ? '暂无上传任务'
                              : _chip == 1
                                  ? '还没有已完成的任务'
                                  : '没有失败的任务',
                        )
                      else
                        for (final task in visible) _TransferCard(task: task),
                      if (_chip == 0 && done.isNotEmpty) ...<Widget>[
                        ProtoSectionHead(
                          title: '最近完成',
                          more: '${done.length} 项',
                          moreIcon: Icons.chevron_right,
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                        ),
                        _DoneList(tasks: done),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TransferUnderlineTab extends StatelessWidget {
  const _TransferUnderlineTab(
      {required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected
                    ? const Color(0xFF1A1A1A)
                    : const Color(0xFF9AA5B4),
              ),
            ),
          ),
          Container(
            width: 26,
            height: 3,
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF1A1A1A) : Colors.transparent,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransferCloudEmpty extends StatelessWidget {
  const _TransferCloudEmpty({required this.description});

  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 30),
      child: Column(
        children: <Widget>[
          const Icon(Icons.cloud_rounded, size: 110, color: Color(0xFFDCE8F5)),
          const SizedBox(height: 12),
          Text(description,
              style: const TextStyle(fontSize: 15, color: Color(0xFF8797AA))),
        ],
      ),
    );
  }
}

class _TransferCard extends StatelessWidget {
  const _TransferCard({required this.task});

  final TransferTask task;

  static const Map<FileCategory, IconData> _icons = <FileCategory, IconData>{
    FileCategory.image: Icons.image,
    FileCategory.doc: Icons.table_chart,
    FileCategory.video: Icons.movie,
    FileCategory.music: Icons.audio_file,
    FileCategory.zip: Icons.folder_zip,
    FileCategory.other: Icons.insert_drive_file,
    FileCategory.all: Icons.insert_drive_file,
  };

  @override
  Widget build(BuildContext context) {
    final store = LocalTransferStore.instance;
    final category = FileCategoryX.fromFileName(task.name);
    // 只有本次 App 会话内发起的任务才持有真实 CancelToken 与重发闭包；
    // 重启后恢复的历史记录不能重发，只提供「移除记录」。
    final bool canRestart = store.canRestart(task.id);
    final String direction =
        task.direction == TransferDirection.upload ? '上传' : '下载';
    final statusMeta = switch (task.status) {
      TransferStatus.running =>
        '$direction中 · ${(task.progress * 100).toStringAsFixed(0)}%',
      // 暂停后请求已被取消，显示的百分比只是取消前的历史值，
      // 明确告诉用户「继续会从头重传」，不伪装成可续传。
      TransferStatus.paused => '已暂停 · 请求已取消（继续将重新开始）',
      TransferStatus.done => '传输完成',
      TransferStatus.failed => '传输失败',
    };
    final control = switch (task.status) {
      TransferStatus.running => Icons.pause,
      TransferStatus.paused => canRestart ? Icons.play_arrow : Icons.close,
      TransferStatus.failed => canRestart ? Icons.refresh : Icons.close,
      TransferStatus.done => Icons.close,
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: QyColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              ProtoTypeIcon(
                icon: _icons[category] ?? Icons.insert_drive_file,
                color: QyColors.primary,
                background: QyColors.primaryLight,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(task.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ProtoText.name135),
                    const SizedBox(height: 3),
                    Text(
                        '${task.sizeLabel.isEmpty ? '' : '${task.sizeLabel} · '}$statusMeta',
                        style: ProtoText.label105),
                    // 失败时如实展示原因（接口返回的错误消息），不再只有
                    // 「传输失败」四个字让用户盲目重试。
                    if (task.status == TransferStatus.failed &&
                        (task.errorMessage ?? '').isNotEmpty) ...<Widget>[
                      const SizedBox(height: 3),
                      Text(
                        task.errorMessage!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10.5, color: QyColors.error),
                      ),
                    ],
                  ],
                ),
              ),
              QyTapScale(
                onTap: () {
                  switch (task.status) {
                    case TransferStatus.running:
                      store.pause(task.id);
                      showQyToast(context, '已暂停，请求已取消');
                    case TransferStatus.paused:
                      if (!canRestart) {
                        store.remove(task.id);
                        showQyToast(context, '已移除记录');
                        return;
                      }
                      store.resume(task.id);
                      showQyToast(context, '已重新发起$direction（从头开始）');
                    case TransferStatus.failed:
                      if (!canRestart) {
                        store.remove(task.id);
                        showQyToast(context, '已移除记录');
                        return;
                      }
                      store.retry(task.id);
                      showQyToast(context, '已重新发起$direction');
                    case TransferStatus.done:
                      store.remove(task.id);
                      showQyToast(context, '已移除记录');
                  }
                },
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: QyColors.surface,
                    shape: BoxShape.circle,
                    border: Border.fromBorderSide(
                        BorderSide(color: QyColors.border)),
                  ),
                  child:
                      Icon(control, size: 17, color: const Color(0xFF475467)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          // 进度条：轨道 + 填充。旧实现用 FractionallySizedBox 包无子
          // DecoratedBox，实机上填充层不绘制（只剩百分比文字）；这里用
          // LayoutBuilder 取真实宽度画填充，轨道也一并画出，进度可读。
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(3)),
            child: SizedBox(
              height: 5,
              child: Stack(
                children: <Widget>[
                  const Positioned.fill(
                    child: ColoredBox(color: QyColors.primaryLight),
                  ),
                  LayoutBuilder(
                    builder:
                        (BuildContext context, BoxConstraints constraints) {
                      final double fillWidth =
                          constraints.maxWidth * task.progress.clamp(0.0, 1.0);
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: fillWidth,
                          decoration: BoxDecoration(
                            borderRadius:
                                const BorderRadius.all(Radius.circular(3)),
                            color: task.status == TransferStatus.failed
                                ? QyColors.error
                                : null,
                            gradient: task.status == TransferStatus.failed
                                ? null
                                : const LinearGradient(
                                    colors: <Color>[
                                      Color(0xFF4C8DFF),
                                      QyColors.mint,
                                    ],
                                  ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          // 上传任务的源路径只在内存里；文件被删 / 想换一个文件时，
          // 用真实的文件选择器重新发起，而不是假装「重试成功」。
          if (canRestart &&
              task.direction == TransferDirection.upload &&
              (task.status == TransferStatus.failed ||
                  task.status == TransferStatus.paused))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Align(
                alignment: Alignment.centerRight,
                child: QyTapScale(
                  onTap: () => _rePickFile(context, task.id),
                  child: const Text(
                    '重新选择文件',
                    style: TextStyle(fontSize: 10, color: QyColors.primary),
                  ),
                ),
              ),
            ),
          Row(
            children: <Widget>[
              Text.rich(
                TextSpan(
                  style: const TextStyle(fontSize: 10, color: QyColors.muted),
                  children: <TextSpan>[
                    TextSpan(
                      text: task.status == TransferStatus.failed
                          ? '失败'
                          : task.status == TransferStatus.paused
                              ? '已暂停'
                              : '${(task.progress * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, color: QyColors.primary),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                switch (task.status) {
                  TransferStatus.done => '已完成',
                  TransferStatus.failed => canRestart ? '可重试' : '可移除',
                  TransferStatus.paused => canRestart ? '可继续' : '可移除',
                  TransferStatus.running => '进行中',
                },
                style: const TextStyle(fontSize: 10, color: QyColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 重新选择文件并上传：选到新文件才移除旧记录，用户取消则原样保留。
  Future<void> _rePickFile(BuildContext context, String oldTaskId) async {
    try {
      final CloudFile? file = await UploadHelper.pickAndUpload(
        replaceTaskId: oldTaskId,
      );
      if (!context.mounted) return;
      if (file == null) {
        showQyToast(context, '已取消，原记录保留');
        return;
      }
      showQyToast(context, '已重新上传 ${file.name}', success: true);
    } on ApiException catch (error) {
      if (error.isCancelled || !context.mounted) return;
      showQyToast(context, '上传失败：${error.message}');
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'transfers_screen#repick');
      if (context.mounted) showQyToast(context, '上传失败，请稍后重试');
    }
  }
}

class _DoneList extends StatelessWidget {
  const _DoneList({required this.tasks});

  final List<TransferTask> tasks;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: QyColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          for (final task in tasks)
            _DoneRow(
              name: task.name,
              sub:
                  '${task.sizeLabel.isEmpty ? '已完成' : task.sizeLabel} · ${task.direction == TransferDirection.upload ? '上传' : '下载'}完成',
            ),
        ],
      ),
    );
  }
}

class _DoneRow extends StatelessWidget {
  const _DoneRow({required this.name, required this.sub});

  final String name;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: QyColors.divider)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: <Widget>[
          const ProtoTypeIcon(
            icon: Icons.check_circle,
            color: QyColors.mintDeep,
            background: QyColors.mintSoft,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ProtoText.name135),
                const SizedBox(height: 3),
                Text(sub, style: ProtoText.label105),
              ],
            ),
          ),
          const Icon(Icons.more_vert, size: 20, color: QyColors.hint),
        ],
      ),
    );
  }
}
