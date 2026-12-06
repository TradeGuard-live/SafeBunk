import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../models/models.dart';
import '../providers/safebunk_store.dart';
import '../services/pdf_export_service.dart';
import '../theme/safebunk_theme.dart';
import 'pdf_preview_screen.dart';

class NoteEditorScreen extends StatefulWidget {
  final Lecture lecture;
  final LectureNote? existingNote;

  const NoteEditorScreen({
    super.key,
    required this.lecture,
    this.existingNote,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late TextEditingController _titleCtrl;
  late List<_EditableBlock> _blocks;
  late List<NoteAttachment> _attachments;
  bool _isImportant = false;
  bool _isFavorite = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingNote;
    _titleCtrl = TextEditingController(
      text: existing?.title ??
          '${widget.lecture.subjectNameSnapshot} — Lecture #${widget.lecture.lectureNumber}',
    );
    _isImportant = existing?.isImportant ?? false;
    _isFavorite = existing?.isFavorite ?? false;
    _attachments = List<NoteAttachment>.from(existing?.attachments ?? []);

    if (existing != null && existing.blocks.isNotEmpty) {
      _blocks = existing.blocks
          .map(
            (b) => _EditableBlock(
              id: b.id,
              type: b.type,
              isHighlighted: b.isHighlighted,
              controller: TextEditingController(text: b.text),
            ),
          )
          .toList();
    } else {
      _blocks = [
        _EditableBlock(
          id: 'b_0',
          type: NoteBlockType.heading1,
          controller: TextEditingController(text: 'Key Concepts'),
        ),
        _EditableBlock(
          id: 'b_1',
          type: NoteBlockType.bullet,
          controller: TextEditingController(),
        ),
      ];
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    for (final b in _blocks) {
      b.controller.dispose();
    }
    super.dispose();
  }

  List<NoteBlock> _collectBlocks() {
    return _blocks
        .map(
          (b) => NoteBlock(
            id: b.id,
            type: b.type,
            text: b.controller.text,
            isHighlighted: b.isHighlighted,
          ),
        )
        .toList();
  }

  Future<void> _save({bool popAfter = true}) async {
    setState(() => _saving = true);
    final store = context.read<SafeBunkStore>();
    final now = DateTime.now();
    final blocks = _collectBlocks();
    final note = LectureNote(
      id: widget.existingNote?.id ?? store.repository.newId(),
      lectureId: widget.lecture.id,
      subjectId: widget.lecture.subjectId,
      subjectFacultyId: widget.lecture.subjectFacultyId,
      title: _titleCtrl.text.trim().isEmpty
          ? 'Lecture #${widget.lecture.lectureNumber} Notes'
          : _titleCtrl.text.trim(),
      blocks: blocks,
      plainText: LectureNote.computePlainText(blocks),
      attachments: _attachments,
      isImportant: _isImportant,
      isFavorite: _isFavorite,
      createdAt: widget.existingNote?.createdAt ?? now,
      updatedAt: now,
    );
    await store.saveLectureNote(note);
    if (mounted) {
      setState(() => _saving = false);
      if (popAfter) Navigator.pop(context, note);
    }
  }

  void _addBlock(NoteBlockType type) {
    setState(() {
      _blocks.add(
        _EditableBlock(
          id: 'b_${DateTime.now().microsecondsSinceEpoch}',
          type: type,
          controller: TextEditingController(),
        ),
      );
    });
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final xfile = await picker.pickImage(source: ImageSource.gallery);
      if (xfile == null) return;
      final size = await File(xfile.path).length();
      setState(() {
        _attachments.add(
          NoteAttachment(
            id: 'att_${DateTime.now().microsecondsSinceEpoch}',
            name: xfile.name,
            path: xfile.path,
            mimeType: 'image/${xfile.path.split('.').last}',
            isImage: true,
            sizeBytes: size,
          ),
        );
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not attach image: $e')),
        );
      }
    }
  }

  Future<void> _pickDocument() async {
    try {
      final res = await FilePicker.platform.pickFiles();
      if (res == null || res.files.isEmpty) return;
      final file = res.files.first;
      if (file.path == null) return;
      setState(() {
        _attachments.add(
          NoteAttachment(
            id: 'att_${DateTime.now().microsecondsSinceEpoch}',
            name: file.name,
            path: file.path!,
            mimeType: file.extension ?? 'document',
            isImage: false,
            sizeBytes: file.size,
          ),
        );
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not attach document: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;
    final existing = widget.existingNote;
    final subject = store.subjectMap[widget.lecture.subjectId];
    final sf = widget.lecture.subjectFacultyId != null
        ? store.subjectFacultyMap[widget.lecture.subjectFacultyId]
        : null;
    final faculty = sf != null ? store.facultyMap[sf.facultyId] : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lecture Note Editor'),
        actions: [
          IconButton(
            tooltip: 'Mark Important',
            icon: Icon(
              _isImportant ? Icons.flag_rounded : Icons.flag_outlined,
              color: _isImportant ? sb.approachingColor : null,
            ),
            onPressed: () => setState(() => _isImportant = !_isImportant),
          ),
          IconButton(
            tooltip: 'Favourite',
            icon: Icon(
              _isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _isFavorite ? Colors.amber : null,
            ),
            onPressed: () => setState(() => _isFavorite = !_isFavorite),
          ),
          IconButton(
            tooltip: 'Export PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () {
              final blocks = _collectBlocks();
              final previewNote = LectureNote(
                id: existing?.id ?? 'preview',
                lectureId: widget.lecture.id,
                subjectId: widget.lecture.subjectId,
                subjectFacultyId: widget.lecture.subjectFacultyId,
                title: _titleCtrl.text.trim(),
                blocks: blocks,
                plainText: LectureNote.computePlainText(blocks),
                attachments: _attachments,
                isImportant: _isImportant,
                isFavorite: _isFavorite,
                createdAt: existing?.createdAt ?? DateTime.now(),
                updatedAt: DateTime.now(),
              );
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PdfPreviewScreen(
                    title: previewNote.title,
                    fileName:
                        'safebunk_lecture_${widget.lecture.lectureNumber}.pdf',
                    buildPdf: () => PdfExportService.generateLectureNotesPdf(
                      documentTitle: previewNote.title,
                      subtitle:
                          '${subject?.name ?? widget.lecture.subjectNameSnapshot} • Lecture #${widget.lecture.lectureNumber}',
                      items: [
                        PdfNoteItem(
                          note: previewNote,
                          lecture: widget.lecture,
                          subject: subject,
                          faculty: faculty,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          FilledButton(
            onPressed: _saving ? null : () => _save(popAfter: true),
            child: const Text('Save'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (existing != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Last edited ${DateFormat('dd MMM yyyy, hh:mm a').format(existing.updatedAt)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: sb.mutedTextColor,
                      ),
                    ),
                  ),
                TextField(
                  controller: _titleCtrl,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Note Title',
                  ),
                ),
                const SizedBox(height: 14),
                ..._blocks.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final block = entry.value;
                  int numberedOrder = 1;
                  if (block.type == NoteBlockType.numbered) {
                    for (int i = idx - 1; i >= 0; i--) {
                      if (_blocks[i].type == NoteBlockType.numbered) {
                        numberedOrder++;
                      } else {
                        break;
                      }
                    }
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: block.isHighlighted ||
                              block.type == NoteBlockType.highlight
                          ? sb.approachingBgColor.withValues(alpha: 0.65)
                          : cs.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: sb.cardBorderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DropdownButton<NoteBlockType>(
                              value: block.type,
                              underline: const SizedBox.shrink(),
                              isDense: true,
                              items: const [
                                DropdownMenuItem(
                                  value: NoteBlockType.heading1,
                                  child: Text('H1 Heading'),
                                ),
                                DropdownMenuItem(
                                  value: NoteBlockType.heading2,
                                  child: Text('H2 Subheading'),
                                ),
                                DropdownMenuItem(
                                  value: NoteBlockType.paragraph,
                                  child: Text('Paragraph'),
                                ),
                                DropdownMenuItem(
                                  value: NoteBlockType.bullet,
                                  child: Text('Bullet Point'),
                                ),
                                DropdownMenuItem(
                                  value: NoteBlockType.numbered,
                                  child: Text('Numbered Item'),
                                ),
                                DropdownMenuItem(
                                  value: NoteBlockType.highlight,
                                  child: Text('Highlight Box'),
                                ),
                              ],
                              onChanged: (t) {
                                if (t != null) {
                                  setState(() => block.type = t);
                                }
                              },
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Toggle Highlight',
                              icon: Icon(
                                Icons.highlight_rounded,
                                size: 19,
                                color: block.isHighlighted
                                    ? sb.approachingColor
                                    : sb.mutedTextColor,
                              ),
                              onPressed: () => setState(
                                () => block.isHighlighted = !block.isHighlighted,
                              ),
                            ),
                            if (_blocks.length > 1)
                              IconButton(
                                tooltip: 'Remove block',
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: sb.mutedTextColor,
                                ),
                                onPressed: () => setState(() {
                                  _blocks.removeAt(idx).controller.dispose();
                                }),
                              ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (block.type == NoteBlockType.bullet)
                              const Padding(
                                padding: EdgeInsets.only(top: 10, right: 8),
                                child: Text(
                                  '•',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              )
                            else if (block.type == NoteBlockType.numbered)
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 12, right: 8),
                                child: Text(
                                  '$numberedOrder.',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            Expanded(
                              child: TextField(
                                controller: block.controller,
                                maxLines: null,
                                style: switch (block.type) {
                                  NoteBlockType.heading1 => const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  NoteBlockType.heading2 => TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: cs.primary,
                                    ),
                                  _ => const TextStyle(fontSize: 14.5),
                                },
                                decoration: const InputDecoration(
                                  hintText: 'Write here...',
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: 6),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                if (_attachments.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Attachments (${_attachments.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ..._attachments.asMap().entries.map((entry) {
                    final att = entry.value;
                    final fileExists = File(att.path).existsSync();
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: att.isImage && fileExists
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  File(att.path),
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Icon(
                                att.isImage
                                    ? Icons.image_outlined
                                    : Icons.insert_drive_file_outlined,
                                color: cs.primary,
                              ),
                        title: Text(
                          att.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${(att.sizeBytes / 1024).toStringAsFixed(1)} KB',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () => setState(
                            () => _attachments.removeAt(entry.key),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),

          // Rich Text Formatting Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(top: BorderSide(color: sb.cardBorderColor)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ToolbarBtn(
                    icon: Icons.title_rounded,
                    label: 'H1',
                    onTap: () => _addBlock(NoteBlockType.heading1),
                  ),
                  _ToolbarBtn(
                    icon: Icons.text_fields_rounded,
                    label: 'H2',
                    onTap: () => _addBlock(NoteBlockType.heading2),
                  ),
                  _ToolbarBtn(
                    icon: Icons.notes_rounded,
                    label: 'Text',
                    onTap: () => _addBlock(NoteBlockType.paragraph),
                  ),
                  _ToolbarBtn(
                    icon: Icons.format_list_bulleted_rounded,
                    label: 'Bullet',
                    onTap: () => _addBlock(NoteBlockType.bullet),
                  ),
                  _ToolbarBtn(
                    icon: Icons.format_list_numbered_rounded,
                    label: 'List',
                    onTap: () => _addBlock(NoteBlockType.numbered),
                  ),
                  _ToolbarBtn(
                    icon: Icons.highlight_rounded,
                    label: 'Highlight',
                    onTap: () => _addBlock(NoteBlockType.highlight),
                  ),
                  _ToolbarBtn(
                    icon: Icons.image_outlined,
                    label: 'Image',
                    onTap: _pickImage,
                  ),
                  _ToolbarBtn(
                    icon: Icons.attach_file_rounded,
                    label: 'File',
                    onTap: _pickDocument,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditableBlock {
  final String id;
  NoteBlockType type;
  bool isHighlighted;
  final TextEditingController controller;

  _EditableBlock({
    required this.id,
    required this.type,
    this.isHighlighted = false,
    required this.controller,
  });
}

class _ToolbarBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ToolbarBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          visualDensity: VisualDensity.compact,
        ),
        icon: Icon(icon, size: 16),
        label: Text(label, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}
