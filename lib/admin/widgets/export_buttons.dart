import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ExportButtons extends StatelessWidget {
  final List<String> headers;
  final List<List<dynamic>> rows;
  final String fileBaseName;
  const ExportButtons(
      {super.key,
      required this.headers,
      required this.rows,
      required this.fileBaseName});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.table_view),
          label: const Text('Export CSV'),
          onPressed: () {
            final csv = const ListToCsvConverter().convert([headers, ...rows]);
            final data = Uint8List.fromList(csv.codeUnits);
            Printing.sharePdf(bytes: data, filename: '$fileBaseName.csv');
          },
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text('Export PDF'),
          onPressed: () async {
            final doc = pw.Document();
            doc.addPage(
              pw.Page(
                build: (context) =>
                    pw.Table.fromTextArray(headers: headers, data: rows),
              ),
            );
            final bytes = await doc.save();
            await Printing.sharePdf(
                bytes: bytes, filename: '$fileBaseName.pdf');
          },
        ),
      ],
    );
  }
}
