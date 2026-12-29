import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/utils/validators.dart';
import '../models/project_model.dart';
import '../models/analysis_model.dart';

class ReportService {
  static Future<Uint8List> generatePdfReport({
    required ProjectModel project,
    required AnalysisModel analysis,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'FLOWSENSE AI',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.cyan700,
                      ),
                    ),
                    pw.Text(
                      'Automated UX & User Flow Audit Report',
                      style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
                    ),
                  ],
                ),
                pw.Text(
                  DateTime.now().toString().split(' ')[0],
                  style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey600),
                ),
              ],
            ),
            pw.Divider(thickness: 1.5, color: PdfColors.cyan700),
            pw.SizedBox(height: 16),

            // Project Details Summary
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Project: ${project.name}',
                    style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('Platform: ${project.platformType} | Total Screens: ${project.screenCount}'),
                  pw.SizedBox(height: 4),
                  pw.Text('Description: ${project.description}'),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Overall Score Card
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                border: pw.Border.all(color: PdfColors.blue300),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Overall UX Score',
                        style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
                      ),
                      pw.Text(
                        'Based on AI Heuristic Analysis & Navigation Friction Engine',
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                  pw.Text(
                    '${analysis.scores.overallUxScore.toInt()}%',
                    style: pw.TextStyle(
                      fontSize: 32,
                      fontWeight: pw.FontWeight.bold,
                      color: analysis.scores.overallUxScore >= 80 ? PdfColors.green700 : PdfColors.orange800,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Scores Breakdown Grid
            pw.Text(
              'UX Metric Breakdown',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: ['Metric Category', 'Score', 'Status Benchmark'],
              data: [
                ['Navigation Depth & Logic', '${analysis.scores.navigationScore.toInt()}%', analysis.scores.navigationScore > 80 ? 'Optimal' : 'Needs Optimization'],
                ['Accessibility (WCAG AA)', '${analysis.scores.accessibilityScore.toInt()}%', analysis.scores.accessibilityScore > 80 ? 'Passed' : 'Requires Focus'],
                ['Screen Density / Complexity', '${analysis.scores.complexityScore.toInt()}%', analysis.scores.complexityScore > 75 ? 'Clean' : 'High Density'],
                ['User Engagement', '${analysis.scores.engagementScore.toInt()}%', 'High'],
                ['Conversion Funnel Flow', '${analysis.scores.conversionScore.toInt()}%', analysis.scores.conversionScore > 80 ? 'Smooth' : 'High Drop-Off'],
                ['Overall Usability Index', '${analysis.scores.usabilityScore.toInt()}%', 'Good'],
              ],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.cyan800),
              rowDecoration: const pw.BoxDecoration(color: PdfColors.grey50),
            ),
            pw.SizedBox(height: 20),

            // Friction Points Section
            pw.Text(
              'Detected UX Friction Points (${analysis.frictionPoints.length})',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.red900),
            ),
            pw.SizedBox(height: 8),
            ...analysis.frictionPoints.map((fric) {
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8),
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.red200),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(fric.title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.red800)),
                        pw.Text('Severity: ${fric.severity.name.toUpperCase()}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.red700)),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text('Screen: ${fric.screenName} | ${fric.problemDescription}', style: const pw.TextStyle(fontSize: 10)),
                    pw.SizedBox(height: 4),
                    pw.Text('Recommendation: ${fric.recommendation}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.green800)),
                  ],
                ),
              );
            }),
            pw.SizedBox(height: 20),

            // AI Recommendations Section
            pw.Text(
              'Actionable AI Recommendations',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
            ),
            pw.SizedBox(height: 8),
            ...analysis.recommendations.map((rec) {
              return pw.Bullet(
                text: '${rec.title}: ${rec.description} (Estimated Impact: ${rec.expectedImpact})',
                style: const pw.TextStyle(fontSize: 10),
              );
            }),

            pw.SizedBox(height: 30),
            pw.Center(
              child: pw.Text(
                'Generated by FlowSense AI - Confidential UX Audit Document',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static Future<void> sharePdfReport({
    required ProjectModel project,
    required AnalysisModel analysis,
  }) async {
    final pdfBytes = await generatePdfReport(project: project, analysis: analysis)
        .timeout(const Duration(seconds: 20));
    final safeName = Validators.sanitizeFileName(project.name);
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: '${safeName}_UX_Report.pdf',
    ).timeout(const Duration(seconds: 20));
  }
}
