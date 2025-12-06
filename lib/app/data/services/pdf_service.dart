// lib/app/data/services/pdf_service.dart
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:eachat/app/data/models/ngoma_payment_model.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

class PdfService extends GetxService {
  Future<Uint8List> generatePaymentReceiptPdf(PaymentModel payment) async {
    try {
      if (kDebugMode) {
        print('🖨️ Generating PDF receipt for payment: ${payment.reference}');
      }

      final pdf = pw.Document();

      final font = await PdfGoogleFonts.nunitoRegular();
      final fontBold = await PdfGoogleFonts.nunitoBold();

      final primaryColor = PdfColor.fromHex('#FE9F00');
      final textColor = PdfColor.fromHex('#333333');
      final lightGrey = PdfColor.fromHex('#EEEEEE');

      final logoWidget = await _buildLogo(primaryColor, fontBold);

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Container(
              padding: const pw.EdgeInsets.all(20),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Container(
                        width: 120,
                        height: 60,
                        alignment: pw.Alignment.centerLeft,
                        child: logoWidget,
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            'Reçu de paiement',
                            style: pw.TextStyle(
                              font: fontBold,
                              fontSize: 18,
                            ),
                          ),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            'Date: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
                            style: pw.TextStyle(
                              font: font,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 20),
                  pw.Divider(color: lightGrey),
                  pw.SizedBox(height: 20),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(15),
                    decoration: pw.BoxDecoration(
                      color: lightGrey,
                      borderRadius: pw.BorderRadius.circular(10),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'Montant',
                              style: pw.TextStyle(
                                font: font,
                                fontSize: 12,
                              ),
                            ),
                            pw.SizedBox(height: 5),
                            pw.Text(
                              payment.formattedAmount,
                              style: pw.TextStyle(
                                font: fontBold,
                                fontSize: 20,
                              ),
                            ),
                          ],
                        ),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 8,
                          ),
                          decoration: pw.BoxDecoration(
                            color: _getStatusColor(payment.status),
                            borderRadius: pw.BorderRadius.circular(10),
                          ),
                          child: pw.Text(
                            payment.statusTranslated,
                            style: pw.TextStyle(
                              font: fontBold,
                              color: PdfColors.white,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    'Détails du paiement',
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 16,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildPdfDetailRow('Référence:', payment.reference, font),
                  _buildPdfDetailRow('Forfait:', payment.packageName, font),
                  _buildPdfDetailRow(
                      'Date de paiement:', payment.formattedDate, font),
                  _buildPdfDetailRow('Description:', payment.description, font),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    'Informations client',
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 16,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildPdfDetailRow('Client:', payment.userName, font),
                  if (payment.city.isNotEmpty) ...[
                    pw.SizedBox(height: 20),
                    pw.Text(
                      'Localisation',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 16,
                      ),
                    ),
                    pw.SizedBox(height: 10),
                    _buildPdfDetailRow('Ville:', payment.city, font),
                  ],
                  pw.Spacer(),
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'Merci d\'avoir choisi Ngoma',
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 14,
                            color: primaryColor,
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          'Ce reçu est généré électroniquement et ne nécessite pas de signature.',
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 10,
                            color: textColor,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                        pw.SizedBox(height: 10),
                        pw.Text(
                          'Support: support@ngoma.app',
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 10,
                            color: textColor,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );

      return pdf.save();
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error generating PDF: $e');
        print('📍 Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  Future<void> sharePaymentReceipt(PaymentModel payment) async {
    try {
      final pdfData = await generatePaymentReceiptPdf(payment);

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/recu_${payment.reference}.pdf');

      await file.writeAsBytes(pdfData);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Reçu de paiement Ngoma',
        subject: 'Reçu de paiement - ${payment.packageName}',
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error sharing PDF: $e');
      }
      Get.snackbar(
        'Erreur',
        'Impossible de partager le PDF: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> saveToDownloads(PaymentModel payment) async {
    try {
      final pdfData = await generatePaymentReceiptPdf(payment);

      Directory? downloadsDir;

      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
        if (!await downloadsDir.exists()) {
          downloadsDir = Directory('/sdcard/Download');
          if (!await downloadsDir.exists()) {
            final directories = await getExternalStorageDirectories(
                type: StorageDirectory.documents);
            if (directories != null && directories.isNotEmpty) {
              downloadsDir = directories.first;
            } else {
              throw Exception(
                  'Impossible de trouver le répertoire de téléchargement');
            }
          }
        }
      } else {
        downloadsDir = await getApplicationDocumentsDirectory();
      }

      final filePath =
          '${downloadsDir.path}/recu_${payment.reference}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File(filePath);

      await file.writeAsBytes(pdfData);

      Get.snackbar(
        'Succès',
        'PDF enregistré dans ${file.path}',
        backgroundColor: Colors.green.withValues(alpha: 0.7),
        colorText: Colors.white,
        duration: Duration(seconds: 5),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving PDF to downloads: $e');
      }
      Get.snackbar(
        'Erreur',
        'Impossible d\'enregistrer le PDF: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> openPdfWithDefaultApp(PaymentModel payment) async {
    try {
      final pdfData = await generatePaymentReceiptPdf(payment);

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/recu_${payment.reference}.pdf');

      await file.writeAsBytes(pdfData);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: '',
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error opening PDF: $e');
      }
      Get.snackbar(
        'Erreur',
        'Impossible d\'ouvrir le PDF: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<pw.Widget> _buildLogo(PdfColor primaryColor, pw.Font fontBold) async {
    try {
      final ByteData data = await rootBundle.load('assets/images/logo.png');
      final Uint8List logoBytes = data.buffer.asUint8List();

      return pw.Row(
        children: [
          pw.Container(
            width: 40,
            height: 40,
            child: pw.Image(
              pw.MemoryImage(logoBytes),
              fit: pw.BoxFit.contain,
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Text(
            'NGOMA',
            style: pw.TextStyle(
              font: fontBold,
              color: primaryColor,
              fontSize: 20,
            ),
          ),
        ],
      );
    } catch (e) {
      return pw.Text(
        'NGOMA',
        style: pw.TextStyle(
          font: fontBold,
          color: primaryColor,
          fontSize: 24,
        ),
      );
    }
  }

  pw.Widget _buildPdfDetailRow(String label, String value, pw.Font font) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 120,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                font: font,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                font: font,
              ),
            ),
          ),
        ],
      ),
    );
  }

  PdfColor _getStatusColor(String status) {
    switch (status) {
      case 'success':
        return PdfColor.fromHex('#4CAF50'); // Vert
      case 'pending':
        return PdfColor.fromHex('#FFA500'); // Orange
      case 'error':
        return PdfColor.fromHex('#F44336'); // Rouge
      case 'cancelled':
        return PdfColor.fromHex('#9E9E9E'); // Gris
      default:
        return PdfColor.fromHex('#2196F3'); // Bleu
    }
  }
}
