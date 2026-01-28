// import 'package:cloud_firestore/cloud_firestore.dart';
//
// class RiskResult {
//   final String level;
//   final double stayMinutes;
//   final String name;
//
//   RiskResult({
//     required this.level,
//     required this.stayMinutes,
//     required this.name,
//   });
// }
//
// class WorkerRiskPredictionService {
//   static Future<List<RiskResult>> analyzeWorkers() async {
//     final snapshot = await FirebaseFirestore.instance
//         .collection('visitors')
//         .doc('guests')
//         .collection('guests')
//         .where('role', isEqualTo: 'Worker')
//         .where('isExited', isEqualTo: true)
//         .get();
//
//     if (snapshot.docs.isEmpty) return [];
//
//     // Calculate stay times
//     List<double> stayTimes = [];
//
//     for (var doc in snapshot.docs) {
//       final entry = (doc['timestamp'] as Timestamp).toDate();
//       final exit = (doc['exitTimestamp'] as Timestamp).toDate();
//       stayTimes.add(exit.difference(entry).inMinutes.toDouble());
//     }
//
//     final average =
//         stayTimes.reduce((a, b) => a + b) / stayTimes.length;
//
//     List<RiskResult> results = [];
//
//     for (int i = 0; i < snapshot.docs.length; i++) {
//       final doc = snapshot.docs[i];
//       final stay = stayTimes[i];
//
//       String risk;
//       if (stay >= 2) {
//         risk = 'HIGH RISK';
//       } else if (stay >= average + 30) {
//         risk = 'HIGH CHANCES';
//       } else {
//         risk = 'NORMAL';
//       }
//
//       results.add(RiskResult(
//         level: risk,
//         stayMinutes: stay,
//         name: doc['name'] ?? 'Unknown',
//       ));
//     }
//
//     return results;
//   }
// }

import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class RiskResult {
  final String name;
  final double stayMinutes;
  final String level;
  final double zScore;

  RiskResult({
    required this.name,
    required this.stayMinutes,
    required this.level,
    required this.zScore,
  });
}

class WorkerRiskMLService {

  static Future<List<RiskResult>> analyzeWorkersML() async {

    final snapshot = await FirebaseFirestore.instance
        .collection('visitors')
        .doc('workers')
        .collection('workers')
        .where('isExited', isEqualTo: true)
        .get();

    if (snapshot.docs.length < 2) {
      // ML needs multiple data points
      return [];
    }

    /// 1️⃣ Extract stay durations
    List<double> stayTimes = [];
    List<Map<String, dynamic>> workers = [];

    for (var doc in snapshot.docs) {
      final Timestamp entryTs = doc['timestamp'];
      final Timestamp exitTs = doc['exitTime'];

      final entry = entryTs.toDate();
      final exit = exitTs.toDate();

      final stay = exit.difference(entry).inMinutes.toDouble();

      stayTimes.add(stay);
      workers.add({
        'name': doc['name'] ?? 'Unknown',
        'stay': stay,
      });
    }

    /// 2️⃣ Calculate ML statistics
    final mean = _mean(stayTimes);
    final stdDev = _stdDev(stayTimes, mean);

    /// 3️⃣ Z-score based risk detection
    List<RiskResult> results = [];

    for (var w in workers) {
      final stay = w['stay'] as double;
      final z = (stay - mean) / stdDev;

      String level;
      if (z >= 2) {
        level = 'HIGH RISK';
      } else if (z >= 1) {
        level = 'HIGH CHANCES';
      } else {
        level = 'NORMAL';
      }

      results.add(
        RiskResult(
          name: w['name'],
          stayMinutes: stay,
          level: level,
          zScore: z,
        ),
      );
    }

    return results;
  }

  static double _mean(List<double> data) =>
      data.reduce((a, b) => a + b) / data.length;

  static double _stdDev(List<double> data, double mean) {
    final variance = data
        .map((x) => pow(x - mean, 2))
        .reduce((a, b) => a + b) /
        data.length;
    return sqrt(variance);
  }
}


