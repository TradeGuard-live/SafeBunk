import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

class PdfPreviewScreen extends StatelessWidget {
  final String title;
  final String fileName;
  final Future<Uint8List> Function() buildPdf;

  const PdfPreviewScreen({
    super.key,
    required this.title,
    required this.fileName,
    required this.buildPdf,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Share PDF',
            icon: const Icon(Icons.share_rounded),
            onPressed: () async {
              final bytes = await buildPdf();
              await Share.shareXFiles(
                [
                  XFile.fromData(
                    bytes,
                    name: fileName,
                    mimeType: 'application/pdf',
                  ),
                ],
                subject: title,
              );
            },
          ),
        ],
      ),
      body: PdfPreview(
        build: (_) => buildPdf(),
        pdfFileName: fileName,
        canChangeOrientation: false,
        canChangePageFormat: false,
      ),
    );
  }
}
