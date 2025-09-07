import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shimmer/shimmer.dart';
import 'my_certificates_page.dart';

class CertificateDetailPage extends StatelessWidget {
  final Event event;

  CertificateDetailPage({required this.event});

  @override
  Widget build(BuildContext context) {
    String formattedEventDate = DateFormat('dd-MM-yyyy').format(event.date);
    String eventName = event.name;
    String studentName = event.studentName;
    String eventFaculty = event.eventFaculty;
    String studentZPRN = event.studentZPRN;
    String eventId = event.eventId;
    String qrData = 'VALIDATED CERTIFICATE\nEvent ID: $eventId\nZPRN: $studentZPRN';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Certificate Details"),
        titleSpacing: 0,
        backgroundColor: const Color(0xff5a7ccf),
      ),
      body: FutureBuilder<Uint8List>(
        future: _buildCertificatePreview(
          formattedEventDate,
          eventName,
          studentName,
          eventFaculty,
          studentZPRN,
          qrData,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            // Show shimmer loading while waiting
            return const ShimmerCertificateLoading();
          } else if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          } else {
            final previewBytes = snapshot.data!;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Card(
                    elevation: 5,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: Colors.black, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: AspectRatio(
                      aspectRatio: PdfPageFormat.a4.landscape.width / PdfPageFormat.a4.landscape.height,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          previewBytes,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: TextEditingController(text: studentName),
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Student Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: TextEditingController(text: eventName),
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Event Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: TextEditingController(text: formattedEventDate),
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Event Date',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Column(
                    children: [
                      // Generate PDF Button
                      SizedBox(
                        width: MediaQuery.of(context).size.width * 0.6,
                        child: ElevatedButton(
                          onPressed: () => generateAndSavePDF(
                            context,
                            formattedEventDate,
                            eventName,
                            studentName,
                            eventFaculty,
                            studentZPRN,
                            qrData,
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            backgroundColor: Colors.black,
                          ),
                          child: const Text(
                            "Generate Certificate PDF",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> generateAndSavePDF(
      BuildContext context,
      String formattedEventDate,
      String eventName,
      String studentName,
      String eventFaculty,
      String studentZPRN,
      String qrData,
      ) async {
    final pdf = pw.Document();

    final ByteData imageData = await rootBundle.load('assets/images/certificate.png');
    final Uint8List imageBytes = imageData.buffer.asUint8List();
    final bgImage = pw.MemoryImage(imageBytes);

    final qrImage = await generateQrImage(qrData);
    final double pageWidth = PdfPageFormat.a4.landscape.width;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (pw.Context context) {
          return pw.Stack(
            children: [
              pw.Positioned.fill(child: pw.Image(bgImage, fit: pw.BoxFit.cover)),
              pw.Positioned(
                top: 166,
                left: (pageWidth - (studentName.length * 10)) / 2.2,
                child: pw.Text(studentName, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
              ),
              pw.Positioned(
                top: 222,
                left: (pageWidth - (eventName.length * 10)) / 2.4,
                child: pw.Text(eventName, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
              ),
              pw.Positioned(
                top: 262,
                left: 145,
                child: pw.Text(formattedEventDate, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
              ),
              pw.Positioned(
                top: 400,
                left: 188,
                child: pw.Text(eventFaculty, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
              ),
              pw.Positioned(
                top: 340,
                left: 508,
                child: pw.Image(qrImage),
              ),
            ],
          );
        },
      ),
    );

    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File("${dir.path}/$eventName-Certificate.pdf");
      await file.writeAsBytes(await pdf.save());

      await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Error: $e")),
      );
    }
  }

  Future<Uint8List> _buildCertificatePreview(
      String formattedEventDate,
      String eventName,
      String studentName,
      String eventFaculty,
      String studentZPRN,
      String qrData,
      ) async {
    final pdf = pw.Document();

    final ByteData imageData = await rootBundle.load('assets/images/certificate.png');
    final Uint8List imageBytes = imageData.buffer.asUint8List();
    final bgImage = pw.MemoryImage(imageBytes);
    final qrImage = await generateQrImage(qrData);
    final double pageWidth = PdfPageFormat.a4.landscape.width;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (pw.Context context) {
          return pw.Stack(
            children: [
              pw.Positioned.fill(child: pw.Image(bgImage, fit: pw.BoxFit.cover)),
              pw.Positioned(
                top: 166,
                left: (pageWidth - (studentName.length * 10)) / 2.2,
                child: pw.Text(studentName, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
              ),
              pw.Positioned(
                top: 222,
                left: (pageWidth - (eventName.length * 10)) / 2.4,
                child: pw.Text(eventName, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
              ),
              pw.Positioned(
                top: 262,
                left: 145,
                child: pw.Text(formattedEventDate, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
              ),
              pw.Positioned(
                top: 400,
                left: 188,
                child: pw.Text(eventFaculty, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
              ),
              pw.Positioned(
                top: 340,
                left: 508,
                child: pw.Image(qrImage),
              ),
            ],
          );
        },
      ),
    );

    // ✅ Render the PDF to an image
    final image = await pdfPreviewImage(pdf);
    return image;
  }

  Future<Uint8List> pdfPreviewImage(pw.Document pdfDoc) async {
    final pages = await Printing.raster(
      await pdfDoc.save(),
      pages: [0],
      dpi: 150,
    ).first;

    final image = await pages.toImage(); // converts to ui.Image
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

}

// Function to generate the QR code image as a Uint8List using QrPainter
Future<pw.MemoryImage> generateQrImage(String qrData) async {
  final qrPainter = QrPainter(
    data: qrData,
    version: QrVersions.auto,
    errorCorrectionLevel: QrErrorCorrectLevel.L,
  );

  final PictureRecorder recorder = PictureRecorder();
  final Canvas canvas = Canvas(recorder, Rect.fromPoints(Offset(0, 0), Offset(200, 200)));
  qrPainter.paint(canvas, const Size(75, 75));
  final picture = recorder.endRecording();
  final img = await picture.toImage(200, 200);
  final ByteData? byteData = await img.toByteData(format: ui.ImageByteFormat.png);
  final Uint8List uint8List = byteData!.buffer.asUint8List();

  return pw.MemoryImage(uint8List);
}
class ShimmerCertificateLoading extends StatelessWidget {
  const ShimmerCertificateLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Big rectangle for certificate preview
          Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(
              height: screenWidth * 0.56, // approx A4 landscape aspect ratio
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black, width: 2),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Text lines simulating text fields
          ...List.generate(3, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Shimmer.fromColors(
                baseColor: Colors.grey.shade300,
                highlightColor: Colors.grey.shade100,
                child: Container(
                  height: 50,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                ),
              ),
            );
          }),

          const SizedBox(height: 16),

          // Two buttons shimmer placeholders
          Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(
              height: 50,
              width: screenWidth * 0.6,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
