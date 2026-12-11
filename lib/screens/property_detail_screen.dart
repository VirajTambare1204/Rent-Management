import 'flat_detail_screen.dart';
import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../services/firestore_service.dart';

class PropertyDetailScreen extends StatelessWidget {
  final PropertyModel property;
  final bool isMarathi;

  const PropertyDetailScreen({
    super.key,
    required this.property,
    required this.isMarathi,
  });

  void _showAddFlatDialog(BuildContext context) {
    final flatController = TextEditingController();
    final consumerController = TextEditingController();
    final service = FirestoreService();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isMarathi ? 'नवीन फ्लॅट जोडा' : 'Add New Flat'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: flatController,
              decoration: InputDecoration(
                labelText: isMarathi ? 'फ्लॅट नंबर (उदा. 101)' : 'Flat Number (e.g. 101)',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: consumerController,
              keyboardType: TextInputType.number,
              maxLength: 12,
              decoration: InputDecoration(
                labelText: isMarathi ? 'महावितरण ग्राहक क्र. (12 अंकी)' : 'Mahavitaran Consumer No.',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isMarathi ? 'रद्द करा' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (flatController.text.trim().isEmpty) return;
              await service.addFlat(
                propertyId: property.id,
                flatNumber: flatController.text.trim(),
                consumerNo: consumerController.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(isMarathi ? 'जतन करा' : 'Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: Text(property.name)),
      body: StreamBuilder<List<FlatModel>>(
        stream: service.getFlats(property.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final flats = snapshot.data ?? [];
          if (flats.isEmpty) {
            return Center(
              child: Text(
                isMarathi
                    ? 'अद्याप कोणतेही फ्लॅट जोडलेले नाहीत.\nखालील + बटणावर क्लिक करा.'
                    : 'No flats added yet.\nTap + below to add one.',
                textAlign: TextAlign.center,
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: flats.length,
            itemBuilder: (context, index) {
              final flat = flats[index];
              final isOccupied = flat.currentTenantUid != null;

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isOccupied ? Colors.green.shade100 : Colors.orange.shade100,
                    child: Icon(
                      Icons.door_front_door,
                      color: isOccupied ? Colors.green.shade800 : Colors.orange.shade800,
                    ),
                  ),
                  title: Text(
                    '${isMarathi ? "फ्लॅट" : "Flat"} ${flat.flatNumber}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${isMarathi ? "ग्राहक क्र." : "Consumer No"}: ${flat.mahavitaranConsumerNo.isEmpty ? "N/A" : flat.mahavitaranConsumerNo}\n'
                    '${isOccupied ? flat.currentTenantName : (isMarathi ? "रिकामे (Vacant)" : "Vacant")}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FlatDetailScreen(
                          flat: flat,
                          isMarathi: isMarathi,
                       ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddFlatDialog(context),
        icon: const Icon(Icons.add),
        label: Text(isMarathi ? 'फ्लॅट जोडा' : 'Add Flat'),
      ),
    );
  }
}