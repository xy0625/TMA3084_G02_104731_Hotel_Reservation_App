import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../ai/gemini_question_page.dart';
import '../booking_form_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _displayName = TextEditingController();

  @override
  void dispose() {
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _updateDisplayName() async {
    final name = _displayName.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter a display name')));
      return;
    }

    await FirebaseAuth.instance.currentUser?.updateDisplayName(name);
    await FirebaseAuth.instance.currentUser?.reload();
    if (!mounted) return;
    _displayName.clear();
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Display name updated')));
  }

  Future<void> _deleteUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await user.delete();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final message = error.code == 'requires-recent-login'
          ? 'Please log out and sign in again before deleting the account.'
          : 'Unable to delete the account.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final providerEmail = user?.providerData
        .map((profile) => profile.email)
        .firstWhere((email) => email != null, orElse: () => null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My StayNest'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Account',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Divider(),
                  _InfoRow(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: providerEmail ?? '-',
                  ),
                  _InfoRow(
                    icon: Icons.badge_outlined,
                    label: 'Display name',
                    value: user?.displayName ?? '-',
                  ),
                  _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Created',
                    value: user?.metadata.creationTime?.toString() ?? '-',
                  ),
                  _InfoRow(
                    icon: Icons.schedule,
                    label: 'Last sign in',
                    value: user?.metadata.lastSignInTime?.toString() ?? '-',
                  ),
                  _InfoRow(
                    icon: Icons.fingerprint,
                    label: 'UID',
                    value: user?.uid ?? '-',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _displayName,
            decoration: const InputDecoration(
              labelText: 'Change display name',
              prefixIcon: Icon(Icons.edit),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _updateDisplayName,
            icon: const Icon(Icons.save),
            label: const Text('Save display name'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const BookingFormPage(),
                ),
              );
            },
            icon: const Icon(Icons.hotel),
            label: const Text('Book a room'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const GeminiQuestionPage(),
                ),
              );
            },
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Ask Gemini'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _deleteUser,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete user'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'My reservations',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('reservations')
                .where('uid', isEqualTo: user?.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Unable to load reservations: ${snapshot.error}');
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final documents = snapshot.data?.docs ?? [];
              if (documents.isEmpty) {
                return const Card(
                  child: ListTile(
                    leading: Icon(Icons.hotel_outlined),
                    title: Text('No reservations yet'),
                  ),
                );
              }

              return Column(
                children: documents.map((document) {
                  final data = document.data();
                  final checkIn = data['checkIn'];
                  final checkInText = checkIn is Timestamp
                      ? MaterialLocalizations.of(context)
                            .formatShortDate(checkIn.toDate())
                      : '-';
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.bed),
                      title: Text(data['hotelName']?.toString() ?? '-'),
                      subtitle: Text(
                        'Guest: ${data['guestName']?.toString() ?? '-'}\n'
                        'Check-in: $checkInText\n'
                        '${data['guests'] ?? '-'} guests • '
                        '${data['roomPreference'] ?? '-'}',
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelMedium),
                Text(value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
