import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'home_page.dart';
import 'chat_page.dart';
import 'post_swap_page.dart';
import 'profile_page.dart';
import 'edit_swap_page.dart';

// Updated data class to include user ID
class SwapperProfile {
  final String userId;
  final String name;
  final String teaches;
  final String learns;
  final String location;
  final String description;

  SwapperProfile({
    required this.userId,
    required this.name,
    required this.teaches,
    required this.learns,
    required this.location,
    required this.description,
  });
}

class SkillSwapPage extends StatefulWidget {
  const SkillSwapPage({super.key});

  @override
  State<SkillSwapPage> createState() => _SkillSwapPageState();
}

class _SkillSwapPageState extends State<SkillSwapPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  Future<void> _logout(BuildContext context) async {
    // Clear SharedPreferences
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);
    await prefs.remove('userName');

    // Sign out from Firebase
    await FirebaseAuth.instance.signOut();

    // Navigate back to the HomePage
    AppTheme.navigateAndReplace(context, const HomePage());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userName = user?.displayName ?? user?.email?.split('@')[0] ?? "Guest";

    return Scaffold(
      appBar: AppBar(
        title: const Text("Skill Swap Hub"),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            },
            tooltip: "My Profile",
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _logout(context),
            tooltip: "Logout",
          )
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting and Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Welcome back, $userName!",
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  "Find swappers near you based on your needs.",
                  style: TextStyle(fontSize: 16, color: AppTheme.darkText),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                    });
                  },
                  decoration: const InputDecoration(
                    hintText: "Search by skill or location...",
                    prefixIcon: Icon(Icons.search, color: AppTheme.secondaryAccent),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),

          // Swappers List from Firestore (NOW READING FROM 'swaps' COLLECTION)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('swaps').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 60, color: Colors.red),
                        const SizedBox(height: 16),
                        Text('Error: ${snapshot.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {}); // Trigger rebuild
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final swaps = snapshot.data?.docs ?? [];

                // Debug: Print all swap data
                print("📦 Total swaps found: ${swaps.length}");

                // Filter swaps and apply search
                final filteredSwaps = swaps.where((doc) {
                  final data = doc.data() as Map<String, dynamic>?;

                  // Debug: Print each swap's data
                  print("📦 Swap ID: ${doc.id}");
                  print("   Data: $data");

                  // Skip swaps that aren't available
                  if (data?['isAvailable'] != true) {
                    print("⚠️ Skipping swap ${doc.id} - not available");
                    return false;
                  }

                  // Skip swaps with null or incomplete data
                  if (data == null || data['userName'] == null) {
                    print("⚠️ Skipping swap ${doc.id} - incomplete data");
                    return false;
                  }

                  // Apply search filter
                  if (_searchQuery.isNotEmpty) {
                    final name = (data['userName'] ?? '').toString().toLowerCase();
                    final teaches = (data['teachSkill'] ?? '').toString().toLowerCase();
                    final learns = (data['learnSkill'] ?? '').toString().toLowerCase();
                    final location = (data['location'] ?? '').toString().toLowerCase();
                    final description = (data['description'] ?? '').toString().toLowerCase();

                    return name.contains(_searchQuery) ||
                        teaches.contains(_searchQuery) ||
                        learns.contains(_searchQuery) ||
                        location.contains(_searchQuery) ||
                        description.contains(_searchQuery);
                  }

                  return true;
                }).toList();

                print("✅ Filtered swaps: ${filteredSwaps.length}");

                if (filteredSwaps.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.people_outline, size: 80, color: AppTheme.subtleLight),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty
                              ? 'No swaps posted yet.\nBe the first to post a swap!'
                              : 'No results found for "$_searchQuery"',
                          textAlign: TextAlign.center,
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
                  padding: const EdgeInsets.all(16.0),
                  itemCount: filteredSwaps.length,
                  itemBuilder: (context, index) {
                    final doc = filteredSwaps[index];
                    final swapData = doc.data() as Map<String, dynamic>? ?? {};

                    // Safely extract data with defaults
                    final profile = SwapperProfile(
                      userId: swapData['userId']?.toString() ?? '',
                      name: swapData['userName']?.toString() ?? 'Unknown User',
                      teaches: swapData['teachSkill']?.toString() ?? 'N/A',
                      learns: swapData['learnSkill']?.toString() ?? 'N/A',
                      location: swapData['location']?.toString() ?? 'Unknown',
                      description: swapData['description']?.toString() ?? '',
                    );

                    return SkillSwapCard(
                      profile: profile,
                      swapId: doc.id,
                      isOwnSwap: swapData['userId']?.toString() == user?.uid,
                      swapData: swapData,
                      onDelete: () async {
                        // Confirm deletion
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
                            await _firestore.collection('swaps').doc(doc.id).delete();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Swap deleted successfully')),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error deleting swap: $e')),
                              );
                            }
                          }
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Navigate to Post Swap Page
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const PostSwapPage()),
          );
        },
        label: const Text("Post a Swap"),
        icon: const Icon(Icons.post_add_rounded),
        backgroundColor: AppTheme.highlightViolet,
        foregroundColor: AppTheme.pureWhite,
      ),
    );
  }
}

class SkillSwapCard extends StatelessWidget {
  final SwapperProfile profile;
  final String swapId;
  final bool isOwnSwap;
  final VoidCallback onDelete;
  final Map<String, dynamic> swapData;

  const SkillSwapCard({
    super.key,
    required this.profile,
    required this.swapId,
    required this.isOwnSwap,
    required this.onDelete,
    required this.swapData,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppTheme.subtleLight,
                  radius: 25,
                  child: Icon(Icons.person, color: AppTheme.primaryDark),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              profile.name,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          ),
                          // Show "You" badge if it's your own swap
                          if (isOwnSwap)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.highlightViolet.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'You',
                                style: TextStyle(
                                  color: AppTheme.highlightViolet,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 16, color: AppTheme.subtleLight),
                          const SizedBox(width: 4),
                          Text(
                            profile.location,
                            style: TextStyle(
                              color: AppTheme.darkText.withOpacity(0.7),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Delete button for own swaps
                if (isOwnSwap)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (value) async {
                      if (value == 'edit') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EditSwapPage(
                              swapId: swapId,
                              swapData: swapData,
                            ),
                          ),
                        );
                      } else if (value == 'toggle') {
                        try {
                          final newStatus = !(swapData['isAvailable'] ?? true);
                          await FirebaseFirestore.instance
                              .collection('swaps')
                              .doc(swapId)
                              .update({
                            'isAvailable': newStatus,
                            'updatedAt': FieldValue.serverTimestamp(),
                          });

                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  newStatus
                                      ? 'Swap marked as available'
                                      : 'Swap marked as unavailable',
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')),
                            );
                          }
                        }
                      } else if (value == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, color: AppTheme.highlightViolet),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'toggle',
                        child: Row(
                          children: [
                            Icon(
                              (swapData['isAvailable'] ?? true)
                                  ? Icons.pause
                                  : Icons.play_arrow,
                              color: AppTheme.secondaryAccent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              (swapData['isAvailable'] ?? true)
                                  ? 'Mark Unavailable'
                                  : 'Mark Available',
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const Divider(height: 25),
            _buildInfoRow(context, "Can Teach", profile.teaches, AppTheme.secondaryAccent),
            const SizedBox(height: 10),
            _buildInfoRow(context, "Wants to Learn", profile.learns, AppTheme.highlightViolet),

            // Show description if it exists
            if (profile.description.isNotEmpty) ...[
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.subtleLight.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: AppTheme.primaryDark),
                        SizedBox(width: 6),
                        Text(
                          "About this swap:",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      profile.description,
                      style: TextStyle(
                        color: AppTheme.darkText.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),
            // Show message button only for other people's swaps
            if (!isOwnSwap)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Debug: Print what we're passing
                    print("🔍 Attempting to open chat with:");
                    print("   Name: ${profile.name}");
                    print("   User ID: ${profile.userId}");

                    // Validate before navigation
                    if (profile.userId.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Error: Cannot message this user (missing ID)"),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    AppTheme.navigateTo(
                      context,
                      ChatPage(
                        recipientName: profile.name,
                        recipientId: profile.userId,
                      ),
                    );
                  },
                  icon: const Icon(Icons.message_rounded),
                  label: Text("Message ${profile.name.split(' ')[0]}"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.highlightViolet,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String title, String skill, Color color) {
    return Row(
      children: [
        Icon(Icons.check_circle_outline_rounded, color: color, size: 20),
        const SizedBox(width: 10),
        Text(
          "$title:",
          style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.darkText),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            skill,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}