import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:qingyun_ui_kit/qingyun_ui_kit.dart';
import '../../core/models/cloud_models.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/cloud_repository.dart';
import '../../core/utils/error_reporter.dart';
import '../../core/utils/upload_helper.dart';
import '../../widgets/proto_widgets.dart';
import '../../core/config/admin_gate.dart';

/// 02 全部文件（对齐 screen-files）。
///
/// - 列表走 lanflare `GET /api/list?pid=&sort=`，排序由后端真实 SQL 完成。
/// - 右上「排序」「更多」、文件/文件夹行尾菜单都是真实操作：
///   重命名、移动到（`/api/folders`）、删除到回收站、批量管理、查看详情。
/// - 分类胶囊是前端扩展名过滤，目录始终单独成组。
/// 全页无任何未接通的占位交互。
class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

/// 目录钻取的返回栈：进入子目录前记录「父 pid + 父名称」。
class _TrailEntry {
  const _TrailEntry(this.pid, this.name);

  final int pid;
  final String name;
}

class _FilesScreenState extends State<FilesScreen> {
  final CloudRepository _repo = CloudRepository();

  int _chip = 0;
  int _pid = 0;
  String _folderName = '我的云盘';
  final List<_TrailEntry> _trail = <_TrailEntry>[];

  bool _loading = true;
  bool _busy = false;
  String? _error;
  List<CloudFile> _files = <CloudFile>[];
  List<CloudFile> _folders = <CloudFile>[];
  FileSort _sort = FileSort.timeDesc;

  bool _selectionMode = false;
  final Set<String> _selected = <String>{};

  static const List<String> _chips = <String>['全部', '文档', '图片', '视频', '音频'];
  static const List<FileCategory> _categories = <FileCategory>[
    FileCategory.all,
    FileCategory.doc,
    FileCategory.image,
    FileCategory.video,
    FileCategory.music,
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final nodes = await _repo.files(
        category: _categories[_chip],
        pid: _pid,
        includeDirs: true,
        sort: _sort,
      );
      if (!mounted) return;
      setState(() {
        _folders = nodes.where((CloudFile n) => n.isDir).toList();
        _files = nodes.where((CloudFile n) => !n.isDir).toList();
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'files_screen#1');
      if (!mounted) return;
      setState(() {
        _error = '加载失败，请检查网络后重试';
        _loading = false;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // 排序（后端 /api/list?sort=）
  // ---------------------------------------------------------------------------

  Future<void> _showSortSheet() async {
    final FileSort? picked = await showModalBottomSheet<FileSort>(
      context: context,
      builder: (BuildContext ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('排序方式',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: QyColors.ink)),
                ),
              ),
              for (final FileSort option in FileSort.values)
                ListTile(
                  dense: true,
                  leading: Icon(
                    option == _sort
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 19,
                    color: option == _sort ? QyColors.primary : QyColors.hint,
                  ),
                  title: Text(option.label,
                      style:
                          const TextStyle(fontSize: 13.5, color: QyColors.ink)),
                  subtitle: Text(option.description,
                      style:
                          const TextStyle(fontSize: 11, color: QyColors.muted)),
                  onTap: () => Navigator.of(ctx).pop(option),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (picked == null || picked == _sort) return;
    setState(() => _sort = picked);
    await _load();
  }

  // ---------------------------------------------------------------------------
  // 右上「更多操作」
  // ---------------------------------------------------------------------------

  Future<void> _showMoreSheet() async {
    final String? action = await showModalBottomSheet<String>(
      context: context,
      builder: (BuildContext ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('更多操作',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: QyColors.ink)),
                ),
              ),
              if (AdminGate.instance.isAdmin)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.cloud_upload_outlined,
                      size: 20, color: QyColors.primary),
                  title: const Text('上传文件', style: TextStyle(fontSize: 13.5)),
                  onTap: () => Navigator.of(ctx).pop('upload'),
                ),
              if (AdminGate.instance.isAdmin)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.checklist,
                      size: 20, color: QyColors.primary),
                  title: const Text('批量管理', style: TextStyle(fontSize: 13.5)),
                  subtitle: const Text('多选后批量删除或移动',
                      style: TextStyle(fontSize: 11, color: QyColors.muted)),
                  onTap: () => Navigator.of(ctx).pop('select'),
                ),
              ListTile(
                dense: true,
                leading:
                    const Icon(Icons.sort, size: 20, color: QyColors.primary),
                title: Text('排序方式 · ${_sort.label}',
                    style: const TextStyle(fontSize: 13.5)),
                onTap: () => Navigator.of(ctx).pop('sort'),
              ),
              if (AdminGate.instance.isAdmin)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.create_new_folder,
                      size: 20, color: QyColors.primary),
                  title: const Text('新建文件夹', style: TextStyle(fontSize: 13.5)),
                  onTap: () => Navigator.of(ctx).pop('mkdir'),
                ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.refresh,
                    size: 20, color: QyColors.primary),
                title: const Text('刷新列表', style: TextStyle(fontSize: 13.5)),
                onTap: () => Navigator.of(ctx).pop('refresh'),
              ),
              if (_pid != 0) ...<Widget>[
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.arrow_upward,
                      size: 20, color: QyColors.primary),
                  title: const Text('返回上一级', style: TextStyle(fontSize: 13.5)),
                  onTap: () => Navigator.of(ctx).pop('up'),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.home_outlined,
                      size: 20, color: QyColors.primary),
                  title: const Text('回到根目录', style: TextStyle(fontSize: 13.5)),
                  onTap: () => Navigator.of(ctx).pop('root'),
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    if (action == 'upload') {
      await _upload();
    } else if (action == 'select') {
      setState(() {
        _selectionMode = true;
        _selected.clear();
      });
    } else if (action == 'sort') {
      await _showSortSheet();
    } else if (action == 'mkdir') {
      await _createFolder();
    } else if (action == 'refresh') {
      await _load();
    } else if (action == 'up') {
      _goUp();
    } else if (action == 'root') {
      _backToRoot();
    }
  }

  // ---------------------------------------------------------------------------
  // 目录钻取
  // ---------------------------------------------------------------------------

  void _openFolder(CloudFile folder) {
    final int? id = int.tryParse(folder.id);
    if (id == null || id <= 0) return;
    _trail.add(_TrailEntry(_pid, _folderName));
    setState(() {
      _pid = id;
      _folderName = folder.name;
    });
    _load();
  }

  void _goUp() {
    if (_trail.isEmpty) return;
    final _TrailEntry entry = _trail.removeLast();
    setState(() {
      _pid = entry.pid;
      _folderName = entry.name;
    });
    _exitSelection();
    _load();
  }

  void _backToRoot() {
    _trail.clear();
    setState(() {
      _pid = 0;
      _folderName = '我的云盘';
    });
    _exitSelection();
    _load();
  }

  // ---------------------------------------------------------------------------
  // 批量选择
  // ---------------------------------------------------------------------------

  void _exitSelection() {
    if (!_selectionMode) return;
    setState(() {
      _selectionMode = false;
      _selected.clear();
    });
  }

  void _toggleSelected(String id) {
    if (!_selectionMode) return;
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  void _toggleSelectAll() {
    final List<String> all = <String>[
      ..._folders.map((CloudFile f) => f.id),
      ..._files.map((CloudFile f) => f.id),
    ];
    final bool allSelected = all.isNotEmpty && all.every(_selected.contains);
    setState(() {
      if (allSelected) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(all);
      }
    });
  }

  List<String> _selectedIds() => _selected.toList(growable: false);

  // ---------------------------------------------------------------------------
  // 通用真实操作：重命名 / 移动 / 删除 / 详情
  // ---------------------------------------------------------------------------

  Future<void> _rename(CloudFile file) async {
    if (_busy) return;
    final TextEditingController controller =
        TextEditingController(text: file.name);
    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(file.isDir ? '重命名文件夹' : '重命名文件'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 255,
          decoration: const InputDecoration(
            labelText: '新名称',
            helperText: '不能包含 / 或 \\',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    controller.dispose();
    final String clean = name?.trim() ?? '';
    if (clean.isEmpty || !mounted) return;
    if (clean.contains('/') || clean.contains('\\')) {
      showQyToast(context, '名称不能包含路径分隔符', success: false);
      return;
    }
    setState(() => _busy = true);
    try {
      await _repo.renameFile(file.id, clean);
      if (!mounted) return;
      showQyToast(context, '已重命名为「$clean」', success: true);
      await _load();
    } on ApiException catch (error) {
      if (mounted) {
        showQyToast(context, '重命名失败：${error.message}', success: false);
      }
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'files_screen#rename');
      if (mounted) showQyToast(context, '重命名失败，请稍后重试', success: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 计算「不能作为移动目标」的目录集合：被选中的目录自身 + 其所有子孙。
  /// 后端 `moveNodes` 也有防环检查，这里是前端提前禁用，避免用户白选。
  Set<int> _blockedFolderIds(
    List<FolderEntry> folders,
    List<String> ids,
  ) {
    final Set<int> folderIds = folders.map((FolderEntry f) => f.id).toSet();
    final Set<int> movingDirs = ids
        .map(int.tryParse)
        .whereType<int>()
        .where((int id) => folderIds.contains(id))
        .toSet();
    final Set<int> blocked = <int>{...movingDirs};
    final List<int> queue = <int>[...movingDirs];
    while (queue.isNotEmpty) {
      final int current = queue.removeAt(0);
      for (final FolderEntry folder in folders) {
        if (folder.pid == current && blocked.add(folder.id)) {
          queue.add(folder.id);
        }
      }
    }
    return blocked;
  }

  Future<void> _moveIds(List<String> ids) async {
    if (ids.isEmpty || _busy) return;
    setState(() => _busy = true);
    List<FolderEntry> folders;
    try {
      folders = await _repo.listFolders();
    } on ApiException catch (error) {
      if (mounted) {
        showQyToast(context, '目录列表获取失败：${error.message}', success: false);
      }
      if (mounted) setState(() => _busy = false);
      return;
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'files_screen#folders');
      if (mounted) showQyToast(context, '目录列表获取失败', success: false);
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (mounted) setState(() => _busy = false);
    if (!mounted) return;

    final Set<int> blocked = _blockedFolderIds(folders, ids);
    final int? target = await showDialog<int>(
      context: context,
      builder: (BuildContext ctx) => _MovePickerDialog(
        folders: folders,
        blocked: blocked,
        currentPid: _pid,
      ),
    );
    if (target == null || !mounted) return;
    if (target == _pid) {
      showQyToast(context, '所选项目已在该目录');
      return;
    }

    setState(() => _busy = true);
    try {
      await _repo.moveFiles(ids, target);
      if (!mounted) return;
      showQyToast(context, '已移动 ${ids.length} 项', success: true);
      _exitSelection();
      await _load();
    } on ApiException catch (error) {
      if (mounted) {
        showQyToast(context, '移动失败：${error.message}', success: false);
      }
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'files_screen#move');
      if (mounted) showQyToast(context, '移动失败，请稍后重试', success: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteIds(List<String> ids) async {
    if (ids.isEmpty || _busy) return;
    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: const Text('移入回收站？'),
            content: Text(
              '共 ${ids.length} 项将移入回收站，可随时在回收站恢复。'
              '文件夹内的文件会一起移入。',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('确认删除'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      await _repo.deleteFiles(ids);
      if (!mounted) return;
      showQyToast(context, '已将 ${ids.length} 项移入回收站', success: true);
      _exitSelection();
      await _load();
    } on ApiException catch (error) {
      if (mounted) {
        showQyToast(context, '删除失败：${error.message}', success: false);
      }
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'files_screen#delete');
      if (mounted) showQyToast(context, '删除失败，请稍后重试', success: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showDetails(CloudFile file) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('项目详情'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _DetailRow(label: '名称', value: file.name),
            _DetailRow(label: '类型', value: file.isDir ? '文件夹' : '文件'),
            _DetailRow(
                label: '分类', value: file.isDir ? '—' : file.category.label),
            _DetailRow(
                label: '大小',
                value: file.isDir
                    ? '—'
                    : (file.sizeLabel.isEmpty ? '—' : file.sizeLabel)),
            _DetailRow(
                label: '创建时间',
                value: file.updatedLabel.isEmpty ? '—' : file.updatedLabel),
            _DetailRow(label: '节点 ID', value: file.id),
            _DetailRow(
                label: '所在目录', value: file.pid == 0 ? '根目录' : '#${file.pid}'),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  /// 单个文件 / 文件夹的操作菜单（行尾图标与文件夹卡片右上角共用）。
  Future<void> _showItemActions(CloudFile file) async {
    final String? action = await showModalBottomSheet<String>(
      context: context,
      builder: (BuildContext ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    file.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: QyColors.ink),
                  ),
                ),
              ),
              ListTile(
                dense: true,
                leading: Icon(
                    file.isDir ? Icons.folder_open : Icons.visibility_outlined,
                    size: 20,
                    color: QyColors.primary),
                title: Text(file.isDir ? '打开文件夹' : '打开预览',
                    style: const TextStyle(fontSize: 13.5)),
                onTap: () => Navigator.of(ctx).pop('open'),
              ),
              if (!file.isDir)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.share,
                      size: 20, color: QyColors.primary),
                  title: const Text('分享', style: TextStyle(fontSize: 13.5)),
                  onTap: () => Navigator.of(ctx).pop('share'),
                ),
              if (AdminGate.instance.isAdmin) ...<Widget>[
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.drive_file_rename_outline,
                      size: 20, color: QyColors.primary),
                  title: const Text('重命名', style: TextStyle(fontSize: 13.5)),
                  onTap: () => Navigator.of(ctx).pop('rename'),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.drive_file_move_outline,
                      size: 20, color: QyColors.primary),
                  title: const Text('移动到…', style: TextStyle(fontSize: 13.5)),
                  onTap: () => Navigator.of(ctx).pop('move'),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.delete_outline,
                      size: 20, color: QyColors.coral),
                  title: const Text('移入回收站',
                      style: TextStyle(fontSize: 13.5, color: QyColors.coral)),
                  onTap: () => Navigator.of(ctx).pop('delete'),
                ),
              ],
              ListTile(
                dense: true,
                leading: const Icon(Icons.info_outline,
                    size: 20, color: QyColors.primary),
                title: const Text('查看详情', style: TextStyle(fontSize: 13.5)),
                onTap: () => Navigator.of(ctx).pop('details'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    if (action == 'open') {
      _openItem(file);
    } else if (action == 'share') {
      await _shareFile(file);
    } else if (action == 'rename') {
      await _rename(file);
    } else if (action == 'move') {
      await _moveIds(<String>[file.id]);
    } else if (action == 'delete') {
      await _deleteIds(<String>[file.id]);
    } else if (action == 'details') {
      _showDetails(file);
    }
  }

  Future<void> _shareFile(CloudFile file) async {
    try {
      final String url = await _repo.shareFile(file.id, expireDays: 7);
      await Clipboard.setData(ClipboardData(text: url));
      if (!mounted) return;
      showQyToast(context, '分享链接已复制', success: true);
    } on ApiException catch (e) {
      if (mounted) showQyToast(context, '分享失败：${e.message}');
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'files_screen#share');
      if (mounted) showQyToast(context, '分享失败，请稍后重试');
    }
  }

  void _openItem(CloudFile file) {
    if (_selectionMode) {
      _toggleSelected(file.id);
      return;
    }
    if (file.isDir) {
      _openFolder(file);
    } else {
      context.push(QyRoutes.preview, extra: file);
    }
  }

  // ---------------------------------------------------------------------------
  // FAB：上传 / 新建文件夹
  // ---------------------------------------------------------------------------

  Future<void> _upload() async {
    try {
      final CloudFile? file = await UploadHelper.pickAndUpload(pid: _pid);
      if (file == null || !mounted) return;
      showQyToast(context, '已上传 ${file.name}', success: true);
      await _load();
    } on ApiException catch (error) {
      // 主动暂停（请求被取消）不是失败，传输页已显示 paused 状态。
      if (error.isCancelled || !mounted) return;
      showQyToast(context, '上传失败：${error.message}', success: false);
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'files_screen#upload');
      if (mounted) showQyToast(context, '上传失败：$error', success: false);
    }
  }

  Future<void> _createFolder() async {
    final TextEditingController controller = TextEditingController();
    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('新建文件夹'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 255,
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
    controller.dispose();
    if (name == null || name.isEmpty || !mounted) return;
    if (name.contains('/') || name.contains('\\')) {
      showQyToast(context, '名称不能包含路径分隔符', success: false);
      return;
    }
    try {
      await _repo.createFolder(name, pid: _pid);
      if (!mounted) return;
      showQyToast(context, '文件夹已创建', success: true);
      await _load();
    } on ApiException catch (error) {
      if (mounted) {
        showQyToast(context, '创建失败：${error.message}', success: false);
      }
    } catch (error, stack) {
      ErrorReporter.report(error, stack, context: 'files_screen#mkdir');
      if (mounted) showQyToast(context, '创建失败，请稍后重试', success: false);
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    void selectItem(CloudFile file) {
      if (_selectionMode) {
        _toggleSelected(file.id);
      } else {
        setState(() {
          _selectionMode = true;
          _selected
            ..clear()
            ..add(file.id);
        });
      }
    }

    return Material(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          _selectionMode ? '已选 ${_selected.length} 项' : '文件',
                          style: const TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                      ),
                      if (_selectionMode) ...<Widget>[
                        IconButton(
                          tooltip: '全选 / 取消全选',
                          onPressed: _toggleSelectAll,
                          icon: const Icon(Icons.select_all_rounded,
                              size: 26, color: Color(0xFF1A1A1A)),
                        ),
                        IconButton(
                          tooltip: '退出多选',
                          onPressed: _exitSelection,
                          icon: const Icon(Icons.close_rounded,
                              size: 26, color: Color(0xFF1A1A1A)),
                        ),
                      ] else ...<Widget>[
                        IconButton(
                          tooltip: '搜索文件',
                          onPressed: () => context.push(QyRoutes.search),
                          icon: const Icon(Icons.search_rounded,
                              size: 27, color: Color(0xFF1A1A1A)),
                        ),
                        IconButton(
                          tooltip: '更多操作',
                          onPressed: _showMoreSheet,
                          icon: const Icon(Icons.more_horiz_rounded,
                              size: 28, color: Color(0xFF1A1A1A)),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_pid != 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: <Widget>[
                        IconButton(
                          tooltip: '返回上一级',
                          onPressed: _goUp,
                          icon: const Icon(Icons.chevron_left_rounded,
                              color: Color(0xFF1A1A1A)),
                        ),
                        Expanded(
                          child: Text(
                            _folderName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, color: QyColors.muted),
                          ),
                        ),
                        IconButton(
                          tooltip: '回到根目录',
                          onPressed: _backToRoot,
                          icon: const Icon(Icons.home_outlined,
                              size: 21, color: Color(0xFF1A1A1A)),
                        ),
                      ],
                    ),
                  ),
                const _FilesSelectionHint(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 2, 8, 0),
                  child: Row(
                    children: <Widget>[
                      TextButton(
                        onPressed: _showSortSheet,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF333333),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text('综合排序', style: TextStyle(fontSize: 14)),
                            SizedBox(width: 3),
                            Icon(Icons.expand_more_rounded, size: 19),
                          ],
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: '筛选与排序',
                        onPressed: _showSortSheet,
                        icon: const Icon(Icons.tune_rounded,
                            size: 23, color: Color(0xFF333333)),
                      ),
                      IconButton(
                        tooltip: '分类',
                        onPressed: _showSortSheet,
                        icon: const Icon(Icons.grid_view_rounded,
                            size: 23, color: Color(0xFF333333)),
                      ),
                    ],
                  ),
                ),
                ProtoChipRow(
                  labels: _chips,
                  activeIndex: _chip,
                  onChanged: (int i) {
                    setState(() => _chip = i);
                    _load();
                  },
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: qyProtoScrollPhysics,
                      padding: const EdgeInsets.only(bottom: 24),
                      children: <Widget>[
                        _FolderGrid(
                          folders: _folders,
                          selectionMode: _selectionMode,
                          selected: _selected,
                          onTap: _openItem,
                          onMore: (CloudFile folder) {
                            _showItemActions(folder);
                          },
                          onSelect: selectItem,
                        ),
                        if (_loading)
                          const Padding(
                            padding: EdgeInsets.all(48),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_error != null)
                          QyEmptyState(
                            title: '加载失败',
                            description: _error!,
                            actionLabel: '重新加载',
                            onAction: () {
                              _load();
                            },
                          )
                        else if (_files.isEmpty && _folders.isEmpty)
                          const QyEmptyState(
                            title: '这里空空如也',
                            description: '当前分类下没有文件，试试上传或切换分类',
                          )
                        else if (_files.isNotEmpty) ...<Widget>[
                          _FileList(
                            files: _files,
                            selectionMode: _selectionMode,
                            selected: _selected,
                            onTap: _openItem,
                            onMore: (CloudFile file) {
                              _showItemActions(file);
                            },
                            onSelect: selectItem,
                          ),
                          ProtoFootNote(
                            '已显示全部 ${_files.length} 个文件',
                            padding: const EdgeInsets.only(top: 12, bottom: 4),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (!_selectionMode)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 6, 0, 104),
                    child: Center(
                      child: _FilesStoragePill(
                          onTap: () => context.push(QyRoutes.storage)),
                    ),
                  )
                else
                  const SizedBox(height: 104),
              ],
            ),
            if (_selectionMode)
              Positioned(
                right: 18,
                bottom: 104,
                left: 18,
                child: _SelectionBar(
                  count: _selected.length,
                  busy: _busy,
                  onMove: () {
                    _moveIds(_selectedIds());
                  },
                  onDelete: () {
                    _deleteIds(_selectedIds());
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 移动目标选择器
// ---------------------------------------------------------------------------

class _MovePickerDialog extends StatelessWidget {
  const _MovePickerDialog({
    required this.folders,
    required this.blocked,
    required this.currentPid,
  });

  final List<FolderEntry> folders;
  final Set<int> blocked;
  final int currentPid;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('移动到…'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (folders.isEmpty && currentPid == 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    '还没有任何文件夹，请先新建。',
                    style: TextStyle(fontSize: 12.5, color: QyColors.muted),
                  ),
                ),
              ListTile(
                dense: true,
                enabled: currentPid != 0,
                leading: const Icon(Icons.home_outlined,
                    size: 20, color: QyColors.primary),
                title: const Text('我的云盘（根目录）', style: TextStyle(fontSize: 13)),
                subtitle: currentPid == 0
                    ? const Text('当前目录',
                        style: TextStyle(fontSize: 10.5, color: QyColors.hint))
                    : null,
                onTap: () => Navigator.of(context).pop(0),
              ),
              for (final FolderEntry folder in folders)
                ListTile(
                  dense: true,
                  enabled:
                      !blocked.contains(folder.id) && folder.id != currentPid,
                  leading: const Icon(Icons.folder_outlined,
                      size: 20, color: QyColors.primary),
                  title: Text(
                    folder.path,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  subtitle: blocked.contains(folder.id)
                      ? const Text('不可移入自身子目录',
                          style:
                              TextStyle(fontSize: 10.5, color: QyColors.coral))
                      : (folder.id == currentPid
                          ? const Text('当前目录',
                              style: TextStyle(
                                  fontSize: 10.5, color: QyColors.hint))
                          : null),
                  onTap: () => Navigator.of(context).pop(folder.id),
                ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 68,
            child: Text(label,
                style: const TextStyle(fontSize: 11.5, color: QyColors.muted)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 11.5, color: QyColors.ink)),
          ),
        ],
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.busy,
    required this.onMove,
    required this.onDelete,
  });

  final int count;
  final bool busy;
  final VoidCallback onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: const BoxDecoration(
        color: QyColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(16)),
        boxShadow: <BoxShadow>[
          BoxShadow(
              color: Color(0x1A1F4899), blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text('已选 $count 项',
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: QyColors.ink)),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: (busy || count == 0) ? null : onMove,
            icon: const Icon(Icons.drive_file_move_outline, size: 17),
            label: const Text('移动', style: TextStyle(fontSize: 12.5)),
          ),
          const SizedBox(width: 4),
          TextButton.icon(
            onPressed: (busy || count == 0) ? null : onDelete,
            icon: const Icon(Icons.delete_outline,
                size: 17, color: QyColors.coral),
            label: const Text('删除',
                style: TextStyle(fontSize: 12.5, color: QyColors.coral)),
          ),
        ],
      ),
    );
  }
}

class _FolderGrid extends StatelessWidget {
  const _FolderGrid({
    required this.folders,
    required this.selectionMode,
    required this.selected,
    required this.onTap,
    required this.onMore,
    this.onSelect,
  });

  final List<CloudFile> folders;
  final bool selectionMode;
  final Set<String> selected;
  final ValueChanged<CloudFile> onTap;
  final ValueChanged<CloudFile> onMore;
  final ValueChanged<CloudFile>? onSelect;

  @override
  Widget build(BuildContext context) {
    if (folders.isEmpty) return const SizedBox.shrink();
    return Column(
      children: <Widget>[
        for (final CloudFile folder in folders)
          _FilesEntryRow(
            name: folder.name,
            meta: folder.updatedLabel,
            selected: selectionMode && selected.contains(folder.id),
            selectionMode: selectionMode,
            onTap: () => onTap(folder),
            onMore: () => onMore(folder),
            onSelect: onSelect == null ? null : () => onSelect!(folder),
            leading: const SizedBox(
              width: 52,
              height: 52,
              child: Icon(Icons.folder_rounded,
                  size: 52, color: Color(0xFF4AA3FF)),
            ),
          ),
      ],
    );
  }
}

class _FileList extends StatelessWidget {
  const _FileList({
    required this.files,
    required this.selectionMode,
    required this.selected,
    required this.onTap,
    required this.onMore,
    this.onSelect,
  });

  final List<CloudFile> files;
  final bool selectionMode;
  final Set<String> selected;
  final ValueChanged<CloudFile> onTap;
  final ValueChanged<CloudFile> onMore;
  final ValueChanged<CloudFile>? onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (final CloudFile file in files)
          _FileRow(
            file: file,
            selected: selectionMode && selected.contains(file.id),
            selectionMode: selectionMode,
            onTap: () => onTap(file),
            onMore: () => onMore(file),
            onSelect: onSelect == null ? null : () => onSelect!(file),
          ),
      ],
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.file,
    required this.selected,
    required this.selectionMode,
    required this.onTap,
    required this.onMore,
    this.onSelect,
  });

  final CloudFile file;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onMore;
  final VoidCallback? onSelect;

  static const Map<FileCategory, IconData> _icons = <FileCategory, IconData>{
    FileCategory.image: Icons.image_rounded,
    FileCategory.doc: Icons.description_rounded,
    FileCategory.video: Icons.movie_rounded,
    FileCategory.music: Icons.audio_file_rounded,
    FileCategory.zip: Icons.folder_zip_rounded,
    FileCategory.other: Icons.insert_drive_file_rounded,
    FileCategory.all: Icons.insert_drive_file_rounded,
  };

  static const Map<FileCategory, Color> _tints = <FileCategory, Color>{
    FileCategory.image: QyColors.primary,
    FileCategory.doc: Color(0xFF35A7E8),
    FileCategory.video: QyColors.amberDeep,
    FileCategory.music: QyColors.violetDeep,
    FileCategory.zip: QyColors.pinkDeep,
    FileCategory.other: QyColors.sub,
    FileCategory.all: QyColors.sub,
  };

  @override
  Widget build(BuildContext context) {
    final Color tint = _tints[file.category] ?? QyColors.sub;
    final String meta = <String>[
      if (file.updatedLabel.isNotEmpty) file.updatedLabel,
      if (file.sizeLabel.isNotEmpty) file.sizeLabel,
    ].join('  ');
    return _FilesEntryRow(
      name: file.name,
      meta: meta,
      selected: selected,
      selectionMode: selectionMode,
      onTap: onTap,
      onMore: onMore,
      onSelect: onSelect,
      leading: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: tint.withAlpha(28),
          borderRadius: const BorderRadius.all(Radius.circular(12)),
        ),
        child: Icon(_icons[file.category] ?? Icons.insert_drive_file_rounded,
            size: 34, color: tint),
      ),
    );
  }
}

class _FilesEntryRow extends StatelessWidget {
  const _FilesEntryRow({
    required this.leading,
    required this.name,
    required this.meta,
    required this.selected,
    required this.selectionMode,
    required this.onTap,
    required this.onMore,
    this.onSelect,
  });

  final Widget leading;
  final String name;
  final String meta;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onMore;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFF2F7FF) : Colors.white,
      child: InkWell(
        onTap: onTap,
        onLongPress: onSelect ?? onMore,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 13, 8, 13),
          child: Row(
            children: <Widget>[
              leading,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, color: Color(0xFF1A1A1A)),
                    ),
                    if (meta.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF9AA5B4)),
                      ),
                    ],
                  ],
                ),
              ),
              if (!selectionMode)
                IconButton(
                  tooltip: '更多操作',
                  onPressed: onMore,
                  constraints:
                      const BoxConstraints(minWidth: 34, minHeight: 48),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_horiz_rounded,
                      size: 20, color: Color(0xFFC3CBD9)),
                ),
              IconButton(
                tooltip: selected ? '取消选择' : '选择',
                onPressed: onSelect ?? onTap,
                constraints: const BoxConstraints(minWidth: 46, minHeight: 48),
                icon: Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 23,
                  color: selected ? QyColors.primary : const Color(0xFFCCD0D7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilesSelectionHint extends StatefulWidget {
  const _FilesSelectionHint();

  @override
  State<_FilesSelectionHint> createState() => _FilesSelectionHintState();
}

class _FilesSelectionHintState extends State<_FilesSelectionHint> {
  bool _visible = true;

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      padding: const EdgeInsets.only(left: 14, right: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          const Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '此网盘为您的私人网盘，长按文件可多选，批量移动或删除',
                style: TextStyle(
                    fontSize: 12.5, color: Color(0xFF667085), height: 1.45),
              ),
            ),
          ),
          IconButton(
            tooltip: '关闭提示',
            onPressed: () => setState(() => _visible = false),
            icon: const Icon(Icons.close_rounded,
                size: 17, color: Color(0xFF9AA5B4)),
          ),
        ],
      ),
    );
  }
}

class _FilesStoragePill extends StatelessWidget {
  const _FilesStoragePill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF5F6F8),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: FutureBuilder<StorageSummary>(
            future: CloudRepository().storageSummary(),
            builder: (BuildContext context, snapshot) {
              final summary = snapshot.data;
              final String label = summary == null
                  ? '剩余空间'
                  : '剩余 ${(summary.totalGb - summary.usedGb).clamp(0, double.infinity).toStringAsFixed(1)} GB';
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(Icons.cloud_outlined,
                      size: 17, color: Color(0xFF9AA5B4)),
                  const SizedBox(width: 7),
                  Text(label,
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFF667085))),
                  const SizedBox(width: 10),
                  const Text('扩容',
                      style: TextStyle(fontSize: 13, color: QyColors.primary)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
