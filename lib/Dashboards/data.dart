import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:open_file/open_file.dart';

class VisitorExcelExportScreen extends StatefulWidget {
  const VisitorExcelExportScreen({super.key});

  @override
  State<VisitorExcelExportScreen> createState() =>
      _VisitorExcelExportScreenState();
}

class _VisitorExcelExportScreenState
    extends State<VisitorExcelExportScreen> {
  bool loading = false;

  Future<void> exportToExcel({
    required String type, // guests / workers
    required String fileName,
  }) async {
    try {
      setState(() => loading = true);

      await Permission.storage.request();

      final snapshot = await FirebaseFirestore.instance
          .collection('visitors')
          .doc(type)
          .collection(type)
          .where('isExited', isEqualTo: true)
          .get();

      if (snapshot.docs.isEmpty) {
        throw 'No $type data found';
      }

      final excel = Excel.createExcel();
      final sheet = excel[type.toUpperCase()];

      sheet.appendRow([
        'Name',
        'Email',
        'Flat',
        'Entry By',
        'Entry Time',
        'Exit Time',
        'Duration (minutes)',
      ]);

      for (var doc in snapshot.docs) {
        final data = doc.data();

        final entry =
        (data['timestamp'] as Timestamp).toDate();
        final exit =
        (data['exitTime'] as Timestamp).toDate();
        final duration =
            exit.difference(entry).inMinutes;

        sheet.appendRow([
          data['name'] ?? '',
          data['email'] ?? '',
          data['flatAddress'] ?? '',
          data['entryBy'] ?? '',
          entry.toString(),
          exit.toString(),
          duration,
        ]);
      }

      final dir = await getExternalStorageDirectory();
      final path = '${dir!.path}/$fileName.xlsx';

      final file = File(path);
      await file.writeAsBytes(excel.encode()!);

      await OpenFile.open(path);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$fileName downloaded')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => loading = false);
    }
  }

  Widget exportButton({
    required String title,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.last.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 32, color: Colors.white),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F8),
      appBar: AppBar(
        title: const Text('Export Visitor Reports'),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF002A52), Color(0xFF1A4D7E)], // Define gradient colors
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ),
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            exportButton(
              title: 'Download Guests Excel',
              icon: Icons.people_alt_rounded,
              colors: [
                Colors.blue.shade400,
                Colors.blue.shade700
              ],
              onTap: () => exportToExcel(
                type: 'guests',
                fileName: 'guest_report',
              ),
            ),
            const SizedBox(height: 20),
            exportButton(
              title: 'Download Workers Excel',
              icon: Icons.badge_rounded,
              colors: [
                Colors.green.shade400,
                Colors.green.shade700
              ],
              onTap: () => exportToExcel(
                type: 'workers',
                fileName: 'worker_report',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
