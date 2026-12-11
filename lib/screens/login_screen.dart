import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  String _selectedRole = 'owner'; // 'owner' or 'tenant'
  String? _verificationId;
  bool _codeSent = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.length != 10) {
      _showMsg('Please enter a valid 10-digit mobile number.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final fullPhone = '+91$phone';

    // If logging in as Tenant, verify the owner has already added this number
    if (_selectedRole == 'tenant') {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('phone', isEqualTo: fullPhone)
          .where('role', isEqualTo: 'tenant')
          .limit(1)
          .get();

      if (snap.docs.isEmpty) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showMsg(
            'No tenant account found for $fullPhone. Ask your property owner to add you first.',
            isError: true,
          );
        }
        return;
      }
    }

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: fullPhone,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Android auto-retrieval / instant verification
        await _signInWithCredential(credential);
      },
      verificationFailed: (FirebaseAuthException e) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showMsg(e.message ?? 'OTP verification failed.', isError: true);
        }
      },
      codeSent: (String verificationId, int? resendToken) {
        if (mounted) {
          setState(() {
            _verificationId = verificationId;
            _codeSent = true;
            _isLoading = false;
          });
          _showMsg('OTP sent to $fullPhone');
        }
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
      },
    );
  }

  Future<void> _verifyManualOtp() async {
    final smsCode = _otpCtrl.text.trim();
    if (_verificationId == null || smsCode.length != 6) {
      _showMsg('Please enter the 6-digit OTP.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final credential = PhoneAuthProvider.credential(
      verificationId: _verificationId!,
      smsCode: smsCode,
    );
    await _signInWithCredential(credential);
  }

  Future<void> _signInWithCredential(PhoneAuthCredential credential) async {
    try {
      final userCred = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCred.user;

      if (user != null && _selectedRole == 'owner') {
        final db = FirebaseFirestore.instance;
        final userDoc = db.collection('users').doc(user.uid);
        final existing = await userDoc.get();

        // Auto-create Owner profile for new owners
        if (!existing.exists) {
          await userDoc.set({
            'uid': user.uid,
            'phone': user.phoneNumber ?? '+91${_phoneCtrl.text.trim()}',
            'role': 'owner',
            'name': _nameCtrl.text.trim().isEmpty ? 'Property Owner' : _nameCtrl.text.trim(),
            'created_at': Timestamp.now(),
          });
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMsg(e.message ?? 'Invalid OTP. Please try again.', isError: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMsg('Login error: $e', isError: true);
      }
    }
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = _selectedRole == 'owner';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.home_work_rounded, size: 72, color: Colors.indigo),
                const SizedBox(height: 12),
                const Text(
                  'Rent Manager',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Select your role to login or create an owner account',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 24),

                // Role Selector: Owner vs Tenant
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'owner',
                      label: Text('Owner'),
                      icon: Icon(Icons.admin_panel_settings),
                    ),
                    ButtonSegment(
                      value: 'tenant',
                      label: Text('Tenant'),
                      icon: Icon(Icons.person),
                    ),
                  ],
                  selected: {_selectedRole},
                  onSelectionChanged: _codeSent
                      ? null
                      : (newSelection) {
                          setState(() => _selectedRole = newSelection.first);
                        },
                ),
                const SizedBox(height: 20),

                // Optional Name field for New Owners
                if (isOwner && !_codeSent) ...[
                  TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Full Name (for new owners)',
                      prefixIcon: Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // 10-Digit Mobile Number
                TextField(
                  controller: _phoneCtrl,
                  enabled: !_codeSent && !_isLoading,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: const InputDecoration(
                    labelText: 'Mobile Number',
                    prefixText: '+91 ',
                    prefixIcon: Icon(Icons.phone_android),
                    border: OutlineInputBorder(),
                  ),
                ),

                // 6-Digit OTP Field (shown after OTP is sent)
                if (_codeSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _otpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'Enter 6-Digit OTP',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : (_codeSent ? _verifyManualOtp : _sendOtp),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _codeSent
                                ? 'Verify OTP & Login'
                                : (isOwner ? 'Send OTP (Owner)' : 'Send OTP (Tenant)'),
                            style: const TextStyle(fontSize: 16),
                          ),
                  ),
                ),

                if (_codeSent)
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => setState(() {
                              _codeSent = false;
                              _otpCtrl.clear();
                            }),
                    child: const Text('Change Mobile Number'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}