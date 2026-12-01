import 'dart:io';
import 'dart:typed_data';

import 'package:prize_bond_checking_app/config/strings/draw_data_strings.dart';
import 'package:prize_bond_checking_app/config/strings/string_tokens.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:uuid/uuid.dart';

import '../models/draw_result_model.dart';
import 'draw_catalog.dart';

class DrawReportService {
  const DrawReportService({this.documentsDirectory = getApplicationDocumentsDirectory, this.openFile = OpenFile.open});

  final Future<Directory> Function() documentsDirectory;
  final Future<OpenResult> Function(String) openFile;

  Future<File> save(DrawResult draw) async {
    final date = CatalogDraw.parseDay(draw.drawDate).toIso8601String().substring(0, 10);
    final denomination = draw.denomination.replaceAll(RegExp(DrawDataStrings.nonDigitPattern), StringTokens.empty);
    final number = draw.drawNumber.replaceAll(RegExp(DrawDataStrings.nonDigitPattern), StringTokens.empty);
    final directory = await documentsDirectory();
    final file = File('${directory.path}${DrawDataStrings.reportPathPrefix}$number${StringTokens.underscore}$denomination${StringTokens.underscore}$date${DrawDataStrings.pdf}');
    final pending = File('${file.path}${StringTokens.period}${const Uuid().v4()}${DrawDataStrings.partText}');
    try {
      await pending.writeAsBytes(await buildPdf(draw), flush: true);
      return await pending.rename(file.path);
    } finally {
      if (await pending.exists()) await pending.delete();
    }
  }

  Future<bool> open(File file) async => (await openFile(file.path)).type == ResultType.done;

  Future<Uint8List> buildPdf(DrawResult draw) {
    final pdf = pw.Document(title: '${DrawDataStrings.simulatedFypResultsDraw}${draw.drawNumber}');
    final blue = PdfColor.fromHex(DrawDataStrings.brandBlueHex);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        header: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 16),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                DrawDataStrings.simulatedFypResults,
                style: pw.TextStyle(color: blue, fontSize: 22, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 6),
              pw.Text('${DrawDataStrings.drawNumberPrefix}${draw.drawNumber}${StringTokens.spacedPipe}${draw.denomination}${StringTokens.spacedPipe}${draw.drawDate}${StringTokens.spacedPipe}${draw.city}'),
              pw.SizedBox(height: 4),
              pw.Text(DrawDataStrings.professorApprovedSampleDataForDemonstrationOnly),
            ],
          ),
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('${DrawDataStrings.page}${context.pageNumber}${DrawDataStrings.ofText}${context.pagesCount}'),
        ),
        build: (_) => [
          pw.Text('${DrawDataStrings.sampleWinnerEntries}${draw.prizeWinners.length}'),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            data: [
              [DrawDataStrings.prize, DrawDataStrings.bondNumber, DrawDataStrings.prizeAmount],
              for (final winner in draw.prizeWinners) [winner.position, winner.number, winner.amount],
            ],
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue50),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          ),
        ],
      ),
    );

    return pdf.save();
  }
}
