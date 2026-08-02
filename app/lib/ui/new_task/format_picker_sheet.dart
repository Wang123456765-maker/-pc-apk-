import 'package:flutter/material.dart';

import '../../engine/format_mapper.dart';
import '../../models/download_task.dart';
import '../../models/format_option.dart';

class FormatPickerResult {
  const FormatPickerResult({
    required this.formatId,
    required this.downloadSubtitles,
    required this.downloadThumbnail,
  });

  final String formatId;
  final bool downloadSubtitles;
  final bool downloadThumbnail;
}

Future<FormatPickerResult?> showFormatPickerSheet(
  BuildContext context, {
  required DownloadTask task,
}) {
  return showModalBottomSheet<FormatPickerResult>(
    context: context,
    isScrollControlled: true,
    builder: (context) => FormatPickerSheet(task: task),
  );
}

class FormatPickerSheet extends StatefulWidget {
  const FormatPickerSheet({super.key, required this.task});

  final DownloadTask task;

  @override
  State<FormatPickerSheet> createState() => _FormatPickerSheetState();
}

class _FormatPickerSheetState extends State<FormatPickerSheet> {
  late final List<FormatOption> _options =
      FormatMapper.optionsForSite(widget.task.site);
  late String _formatId = _options.first.id;
  late bool _subs = widget.task.downloadSubtitles;
  late bool _thumb = widget.task.downloadThumbnail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.task.title ?? widget.task.url,
            style: Theme.of(context).textTheme.titleMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _formatId,
            decoration: const InputDecoration(labelText: '清晰度'),
            items: [
              for (final o in _options)
                DropdownMenuItem(value: o.id, child: Text(o.label)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _formatId = v);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('下载字幕'),
            value: _subs,
            onChanged: (v) => setState(() => _subs = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('下载封面'),
            value: _thumb,
            onChanged: (v) => setState(() => _thumb = v),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop(FormatPickerResult(
                formatId: _formatId,
                downloadSubtitles: _subs,
                downloadThumbnail: _thumb,
              ));
            },
            child: const Text('加入下载队列'),
          ),
        ],
      ),
    );
  }
}
