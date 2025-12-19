import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'home_page.dart';
import 'edit_swap_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> _logout(BuildContext context) async {
    // Clear SharedPreferences
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);
    await prefs.remove('userName');

    // Sign out from Firebase
    await FirebaseAuth.instance.signOut();

    // Navigate back to the HomePage
    if (context.mounted) {
      AppTheme.navigateAndReplace(context, const HomePage());
    }
  }

  Future<void> _deleteSwap(String swapId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Swap'),
        content: const Text('Are you sure you want to delete this swap?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _firestore.collection('swaps').doc(swapId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Swap deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting swap: $e')),
          );
        }
      }
    }
  }

  Future<void> _toggleSwapAvailability(String swapId, bool currentStatus) async {
    try {
      await _firestore.collection('swaps').doc(swapId).update({
        'isAvailable': !currentStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              currentStatus ? 'Swap marked as unavailable' : 'Swap marked as available',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating swap: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Not logged in')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Profile"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _logout(context),
            tooltip: "Logout",
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile Header
            StreamBuilder<DocumentSnapshot>(
              stream: _firestore.collection('users').doc(user.uid).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final userData = snapshot.data?.data() as Map<String, dynamic>?;
                final name = userData?['name'] ?? 'User';
                final email = userData?['email'] ?? user.email ?? '';
                final location = userData?['location'] ?? 'Not set';
                final teachSkill = userData?['teachSkill'] ?? 'Not set';
                final learnSkill = userData?['learnSkill'] ?? 'Not set';

                return Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.highlightViolet, AppTheme.secondaryAccent],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppTheme.pureWhite,
                        radius: 50,
                        child: Icon(
                          Icons.person,
                          size: 50,
                          color: AppTheme.highlightViolet,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.pureWhite,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.pureWhite.withOpacity(0.9),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.location_on, color: AppTheme.pureWhite, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            location,
                            style: const TextStyle(color: AppTheme.pureWhite),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.school,
                              label: 'Can Teach',
                              value: teachSkill,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.lightbulb,
                              label: 'Wants to Learn',
                              value: learnSkill,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),

            // My Swaps Section
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(Icons.swap_horiz, color: AppTheme.highlightViolet),
                  SizedBox(width: 8),
                  Text(
                    'My Swaps',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                ],
              ),
            ),

            // Swaps List
            StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('swaps')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final swaps = snapshot.data?.docs ?? [];

                if (swaps.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      children: [
                        Icon(
                          Icons.post_add_rounded,
                          size: 60,
                          color: AppTheme.subtleLight,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No swaps posted yet',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppTheme.darkText.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: swaps.length,
                  itemBuilder: (context, index) {
                    final doc = swaps[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final swapId = doc.id;

                    return _buildSwapCard(swapId, data);
                  },
                );
              },
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.pureWhite.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.pureWhite, size: 24),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: AppTheme.pureWhite.withOpacity(0.9),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.pureWhite,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSwapCard(String swapId, Map<String, dynamic> data) {
    final isAvailable = data['isAvailable'] ?? true;
    final teachSkill = data['teachSkill'] ?? 'N/A';
    final learnSkill = data['learnSkill'] ?? 'N/A';
    final location = data['location'] ?? 'Unknown';
    final description = data['description'] ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status and Actions Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isAvailable
                        ? Colors.green.withOpacity(0.2)
                        : Colors.orange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isAvailable ? Icons.check_circle : Icons.pause_circle,
                        size: 16,
                        color: isAvailable ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isAvailable ? 'Available' : 'Unavailable',
                        style: TextStyle(
                          color: isAvailable ? Colors.green : Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Toggle availability
                IconButton(
                  icon: Icon(
                    isAvailable ? Icons.pause : Icons.play_arrow,
                    color: AppTheme.secondaryAccent,
                  ),
                  onPressed: () => _toggleSwapAvailability(swapId, isAvailable),
                  tooltip: isAvailable ? 'Mark as unavailable' : 'Mark as available',
                ),
                // Edit button
                IconButton(
                  icon: const Icon(Icons.edit, color: AppTheme.highlightViolet),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditSwapPage(
                          swapId: swapId,
                          swapData: data,
                        ),
                      ),
                    );
                  },
                  tooltip: 'Edit swap',
                ),
                // Delete button
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _deleteSwap(swapId),
                  tooltip: 'Delete swap',
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),

            // Skills
            _buildSkillRow('Can Teach:', teachSkill, AppTheme.secondaryAccent),
            const SizedBox(height: 8),
            _buildSkillRow('Wants to Learn:', learnSkill, AppTheme.highlightViolet),
            const SizedBox(height: 8),

            // Location
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: AppTheme.subtleLight),
                const SizedBox(width: 4),
                Text(
                  location,
                  style: TextStyle(
                    color: AppTheme.darkText.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
              ],
            ),

            // Description
            if (description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.subtleLight.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  description,
                  style: TextStyle(
                    color: AppTheme.darkText.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSkillRow(String label, String skill, Color color) {
    return Row(
      children: [
        Icon(Icons.check_circle_outline, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppTheme.darkText,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            skill,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}