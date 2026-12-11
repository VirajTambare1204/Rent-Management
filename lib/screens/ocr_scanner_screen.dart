import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../models/app_models.dart';
import '../services/firestore_service.dart';
import '../services/ocr_service.dart';

class OcrScannerScreen extends StatefulWidget {
  final bool isMarathi;

  const OcrScannerScreen({super.key, required this.isMarathi});

  @override
  State<OcrScannerScreen> createState() => _OcrScannerScreenState();
}

class _OcrScannerScreenState extends State<OcrScannerScreen> {
  final _picker = ImagePicker();
  final _ocrService = OcrService();
  final _firestoreService = FirestoreService();

  final _consumerCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();

  File? _selectedImage;
  FlatModel? _matchedFlat;
  bool _isScanning = false;
  bool _isSaving = false;
  String? _statusMessage;

  @override
  void dispose() {
    _ocrService.dispose();
    _consumerCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndScan(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;

    setState(() {
      _selectedImage = File(picked.path);
      _isScanning = true;
      _matchedFlat = null;
      _statusMessage = null;
    });

    try {
      final result = await _ocrService.scanMahavitaranBill(_selectedImage!);
      _consumerCtrl.text = result.consumerNumber ?? '';
      _amountCtrl.text = result.payableAmount != null
          ? result.payableAmount!.toStringAsFixed(0)
          : '';

      if (result.consumerNumber != null) {
        await _lookupFlat(result.consumerNumber!);
      } else {
        setState(() {
          _statusMessage = widget.isMarathi
              ? 'ग्राहक क्रमांक सापडला नाही. कृपया स्वतः प्रविष्ट करा.'
              : 'Consumer number not detected. Please enter manually.';
        });
      }
    } catch (e) {
      setState(() => _statusMessage = 'Scan error: $e');
    } finally {
      setState(() => _isScanning = false);
    }
  }

  Future<void> _lookupFlat(String consumerNo) async {
    if (consumerNo.trim().isEmpty) return;
    final flat = await _firestoreService.findFlatByConsumerNo(consumerNo);
    setState(() {
      _matchedFlat = flat;
      if (flat == null) {
        _statusMessage = widget.isMarathi
            ? 'या ग्राहक क्रमांकाचा कोणताही फ्लॅट सापडला नाही.'
            : 'No flat found with this consumer number.';
      } else if (flat.currentTenantUid == null) {
        _statusMessage = widget.isMarathi
            ? 'फ्लॅट ${flat.flatNumber} सापडला, पण तो सध्या रिकामा आहे.'
            : 'Flat ${flat.flatNumber} found, but it is currently vacant.';
      } else {
        _statusMessage = null;
      }
    });
  }

  Future<void> _assignBill() async {
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (_matchedFlat == null || _matchedFlat!.currentTenantUid == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isMarathi
                ? 'कृपया वैध फ्लॅट, भाडेकरू आणि रक्कम तपासा.'
                : 'Please verify the matched flat, tenant, and bill amount.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    await _firestoreService.addLightBillTransaction(
      flatId: _matchedFlat!.id,
      tenantUid: _matchedFlat!.currentTenantUid!,
      amount: amount,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isMarathi
              ? '₹${amount.toStringAsFixed(0)} चे लाईट बिल ${_matchedFlat!.currentTenantName} यांना जोडले!'
              : '₹${amount.toStringAsFixed(0)} light bill assigned to ${_matchedFlat!.currentTenantName}!',
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.isMarathi;

    return Scaffold(
      appBar: AppBar(
        title: Text(m ? 'लाईट बिल स्कॅनर (OCR)' : 'Light Bill Scanner (OCR)'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isScanning ? null : () => _pickAndScan(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: Text(m ? 'फोटो काढा' : 'Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isScanning ? null : () => _pickAndScan(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: Text(m ? 'गॅलरी' : 'Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_selectedImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(_selectedImage!, height: 180, fit: BoxFit.cover),
            ),
          if (_isScanning) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _consumerCtrl,
            keyboardType: TextInputType.number,
            maxLength: 12,
            decoration: InputDecoration(
              labelText: m ? 'महावितरण ग्राहक क्र. (12 अंकी)' : 'Mahavitaran Consumer No.',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: const Icon(Icons.search),
                onPressed: () => _lookupFlat(_consumerCtrl.text),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: m ? 'देय रक्कम (₹)' : 'Payable Amount (₹)',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (_statusMessage != null)
            Text(_statusMessage!, style: const TextStyle(color: Colors.red)),
          if (_matchedFlat != null && _matchedFlat!.currentTenantUid != null)
            Card(
              color: Colors.green.shade50,
              child: ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: Text(
                  '${m ? "फ्लॅट" : "Flat"} ${_matchedFlat!.flatNumber} — ${_matchedFlat!.currentTenantName}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(m ? 'भाडेकरू सापडला' : 'Matched active tenant'),
              ),
            ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: (_isSaving || _matchedFlat?.currentTenantUid == null)
                  ? null
                  : _assignBill,
              icon: const Icon(Icons.send),
              label: _isSaving
                  ? const CircularProgressIndicator()
                  : Text(m ? 'भाडेकरूला बिल पाठवा' : 'Assign Light Bill to Tenant'),
            ),
          ),
        ],
      ),
    );
  }
}