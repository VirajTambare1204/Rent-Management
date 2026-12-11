import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';
import 'owner_dashboard.dart';
import 'tenant_dashboard.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  Future<String> _resolveUserRole(User user) async {
    final db = FirebaseFirestore.instance;

    // 1. Check direct UID doc (created for new self-registered owners)
    final uidDoc = await db.collection('users').doc(user.uid).get();
    if (uidDoc.exists) {
      return (uidDoc.data()?['role'] as String?) ?? 'owner';
    }

    // 2. Fallback: look up by phone number (for pre-added owners & onboarded tenants)
    if (user.phoneNumber != null) {
      final phoneSnap = await db
          .collection('users')
          .where('phone', isEqualTo: user.phoneNumber)
          .limit(1)
          .get();
      if (phoneSnap.docs.isNotEmpty) {
        return (phoneSnap.docs.first.data()['role'] as String?) ?? 'tenant';
      }
    }

    return 'unknown';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = authSnap.data;
        if (user == null) {
          return const LoginScreen();
        }

        return FutureBuilder<String>(
          future: _resolveUserRole(user),
          builder: (context, roleSnap) {
            if (roleSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            final role = roleSnap.data ?? 'unknown';
            if (role == 'owner') {
              return const OwnerDashboard();
            } else if (role == 'tenant') {
              return const TenantDashboard();
            }

            // Safety fallback if a user document wasn't found
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Account role not found.'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => FirebaseAuth.instance.signOut(),
                      child: const Text('Back to Login'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}