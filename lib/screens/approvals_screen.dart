import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/app_models.dart';
import '../services/firestore_service.dart';
import 'dart:convert';

class ApprovalsScreen extends StatelessWidget {
  final bool isMarathi;

  const ApprovalsScreen({super.key, required this.isMarathi});

  Future<void> _openWhatsApp(String phone, String message) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = FirestoreService();

    return Scaffold(
      appBar: AppBar(
        title: Text(isMarathi ? 'पेमेंट मंजुरी' : 'Payment Approvals'),
      ),
      body: StreamBuilder<List<TransactionModel>>(
        stream: service.getPendingApprovals(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return Center(
              child: Text(
                isMarathi ? 'कोणतेही पेमेंट मंजुरीसाठी प्रलंबित नाही.' : 'No payments pending approval.',
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final tx = items[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tx.type} — ₹${tx.amount.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text('${tx.date.day}/${tx.date.month}/${tx.date.year}'),
                      if (tx.receiptImageUrl != null && tx.receiptImageUrl!.isNotEmpty) ...[
                         const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: tx.receiptImageUrl!.startsWith('http')
                            ? Image.network(tx.receiptImageUrl!, height: 180, fit: BoxFit.cover)
                            : Image.memory(
                                base64Decode(tx.receiptImageUrl!),
                                height: 180,
                                fit: BoxFit.cover,
                              ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                              onPressed: () => service.updateTransactionStatus(tx.id, 'Approved'),
                              icon: const Icon(Icons.check),
                              label: Text(isMarathi ? 'मंजूर करा' : 'Approve'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                              onPressed: () => service.updateTransactionStatus(tx.id, 'Rejected'),
                              icon: const Icon(Icons.close),
                              label: Text(isMarathi ? 'नाकारा' : 'Reject'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}