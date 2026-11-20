import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.purple,
        centerTitle: true,
        toolbarHeight: 70,
        title: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Text(
              "స్వయంవికాసం",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              "మెరుగైన భవిష్యత్తు కోసం",
              style: TextStyle(
                fontSize: 12,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(FirebaseAuth.instance.currentUser?.uid)
              .get(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Center(child: Text("Error loading profile data"));
            }

            // Extract user data from Firestore document
            final data = snapshot.data?.data() as Map<String, dynamic>?;

            final name = data?['name'] ?? 'N/A';
            final phone = data?['phone'] ?? 'N/A';
            final email = FirebaseAuth.instance.currentUser?.email ?? data?['email'] ?? 'N/A';
            final district = data?['district'] ?? 'N/A';
            final mandal = data?['mandal'] ?? 'N/A';
            final village = data?['village|city'] ?? 'N/A';

            return SingleChildScrollView(
              child: Column(
                children: [
                  const Center(
                    child: Text(
                      "Profile",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Profile Details Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          _buildProfileRow("Name", name),
                          const Divider(),
                          _buildProfileRow("Phone", phone),
                          const Divider(),
                          _buildProfileRow("Email", email),
                          const Divider(),
                          _buildProfileRow("District", district),
                          const Divider(),
                          _buildProfileRow("Mandal", mandal),
                          const Divider(),
                          _buildProfileRow("Village|City", village),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                        Navigator.pushReplacementNamed(
                          context,
                          '/login',
                        );
                      },
                      child: const Text("Logout"),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),

    );

  }

  Widget _buildProfileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

}