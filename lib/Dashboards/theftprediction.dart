import 'package:flutter/material.dart';
import '../prediction.dart';

class WorkerRiskScreen extends StatefulWidget {
  const WorkerRiskScreen({super.key});

  @override
  State<WorkerRiskScreen> createState() => _WorkerRiskScreenState();
}

class _WorkerRiskScreenState extends State<WorkerRiskScreen> {
  bool loading = true;
  List<RiskResult> results = [];
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await WorkerRiskMLService.analyzeWorkersML();
      setState(() {
        results = data;
        loading = false;
      });
    } catch (e) {
      setState(() {
        error = 'Failed to load risk analysis';
        loading = false;
      });
    }
  }

  Color _color(String level) {
    if (level == 'HIGH RISK') return Colors.red;
    if (level == 'HIGH CHANCES') return Colors.orange;
    return Colors.green;
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.insights_outlined, size: 70, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'There is no risk for now',
            style: TextStyle(fontSize: 16,color: Colors.green, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 6),
          Text(
            'Exited worker records will appear here',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.error_outline, size: 70, color: Colors.red),
          SizedBox(height: 10),
          Text(
            'Something went wrong',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
          title: const Text('Worker Risk Analysis'),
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
          : error != null
          ? _errorState()
          : results.isEmpty
          ? _emptyState()
          : ListView.builder(
        itemCount: results.length,
        itemBuilder: (_, i) {
          final r = results[i];
          return Card(
            margin: const EdgeInsets.all(8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              tileColor: Colors.grey.shade200,
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _iconBgColor(r.level),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _riskIcon(r.level),
                  color: _color(r.level),
                ),
              ),
              title: Text(
                r.name,
                style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black),
              ),
              subtitle: Text('Stay: ${r.stayMinutes.toInt()} minutes', style: TextStyle(color: Colors.black),),
              trailing: Text(
                r.level,
                style: TextStyle(
                  color: _color(r.level),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

IconData _riskIcon(String level) {
  if (level == 'HIGH RISK') return Icons.warning_rounded;
  if (level == 'HIGH CHANCES') return Icons.trending_up_rounded;
  return Icons.check_circle_rounded;
}

Color _iconBgColor(String level) {
  if (level == 'HIGH RISK') return Colors.red.withOpacity(0.15);
  if (level == 'HIGH CHANCES') return Colors.orange.withOpacity(0.15);
  return Colors.green.withOpacity(0.15);
}
