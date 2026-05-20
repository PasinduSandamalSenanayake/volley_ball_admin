import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PlayerListScreen extends StatefulWidget {
  const PlayerListScreen({super.key});

  @override
  State<PlayerListScreen> createState() => _PlayerListScreenState();
}

class _PlayerListScreenState extends State<PlayerListScreen> {
  File? _selectedImage;
  bool _isUploading = false;

  // --- IMAGE PICKER LOGIC ---
  Future<void> _pickImage(void Function(void Function()) setDialogState) async {
    final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 50
    );
    if (pickedFile != null) {
      // Set state for both the screen and the dialog view
      setState(() => _selectedImage = File(pickedFile.path));
      setDialogState(() {});
    }
  }

  Future<String?> _uploadImage(String uniqueId) async {
    if (_selectedImage == null) return null;
    try {
      final ref = FirebaseStorage.instance.ref().child('player_photos/$uniqueId.jpg');
      await ref.putFile(_selectedImage!);
      return await ref.getDownloadURL();
    } catch (e) {
      debugPrint("Storage Upload Error: $e");
      return null;
    }
  }

  // --- DELETE LOGIC ---
  void _deletePlayer(String docId) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Player"),
        content: const Text("Are you sure you want to remove this player?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Delete", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(docId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Player removed successfully.")),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  // --- UPDATE LOGIC ---
  void _showEditPlayerDialog(Map<String, dynamic> data, String docId) {
    final nameController = TextEditingController(text: data['name']);
    final jerseyController = TextEditingController(text: data['jerseyNumber']);
    final positionController = TextEditingController(text: data['position']);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Edit ${data['name']}"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: "Full Name")),
              TextField(controller: jerseyController, decoration: const InputDecoration(labelText: "Jersey #"), keyboardType: TextInputType.number),
              TextField(controller: positionController, decoration: const InputDecoration(labelText: "Position")),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('users').doc(docId).update({
                'name': nameController.text.trim(),
                'jerseyNumber': jerseyController.text.trim(),
                'position': positionController.text.trim(),
              });
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  // --- CREATE LOGIC ---
  // --- CREATE LOGIC ---
  void _showAddPlayerDialog() {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final jerseyController = TextEditingController();
    final positionController = TextEditingController();

    _selectedImage = null;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Add New Player"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () => _pickImage(setDialogState),
                  child: CircleAvatar(
                    radius: 45,
                    backgroundColor: Colors.orange.withOpacity(0.1),
                    backgroundImage: _selectedImage != null ? FileImage(_selectedImage!) : null,
                    child: _selectedImage == null
                        ? const Icon(Icons.add_a_photo, size: 30, color: Colors.orange)
                        : null,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(controller: nameController, decoration: const InputDecoration(labelText: "Full Name")),
                TextField(controller: emailController, decoration: const InputDecoration(labelText: "Email"), keyboardType: TextInputType.emailAddress),
                TextField(controller: jerseyController, decoration: const InputDecoration(labelText: "Jersey #"), keyboardType: TextInputType.number),
                TextField(controller: positionController, decoration: const InputDecoration(labelText: "Position")),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: _isUploading ? null : () async {
                final targetEmail = emailController.text.trim();
                final targetName = nameController.text.trim();

                if (targetName.isEmpty || targetEmail.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Name and Email are required fields!"), backgroundColor: Colors.red)
                  );
                  return;
                }

                setDialogState(() => _isUploading = true);
                setState(() => _isUploading = true);

                // 🛠️ CREATE SECONDARY APP INSTANCE LOGIC
                // This lets the admin provision accounts without logging out of their dashboard session context
                FirebaseApp? secondaryApp;
                String? newPlayerUid;

                try {
                  secondaryApp = await Firebase.initializeApp(
                    name: 'PlayerProvisioningApp',
                    options: Firebase.app().options,
                  );

                  FirebaseAuth secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

                  // 🟢 STEP 1: Create the new player in Firebase Auth with a default initial password
                  UserCredential userCredential = await secondaryAuth.createUserWithEmailAndPassword(
                    email: targetEmail,
                    password: "welcome", // 🔑 Assign your global starting password structure here
                  );

                  newPlayerUid = userCredential.user?.uid;
                } on FirebaseAuthException catch (authError) {
                  String errMsg = authError.message ?? "Authentication Error";
                  if (authError.code == 'email-already-in-use') {
                    errMsg = "This email is already registered in Authentication!";
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(errMsg), backgroundColor: Colors.red)
                  );
                } catch (e) {
                  debugPrint("Secondary Auth setup failed: $e");
                } finally {
                  // Instantly delete the temporary engine connection channel link to avoid system leaks
                  if (secondaryApp != null) {
                    await secondaryApp.delete();
                  }
                }

                // 🟢 STEP 2: Write profile values directly into Firestore if Auth passed successfully
                if (newPlayerUid != null) {
                  try {
                    String? imageUrl;
                    if (_selectedImage != null) {
                      imageUrl = await _uploadImage(newPlayerUid);
                    }

                    // Map the Firestore Document ID to explicitly match the new Auth profile UID
                    await FirebaseFirestore.instance.collection('users').doc(newPlayerUid).set({
                      'uid': newPlayerUid,
                      'name': targetName,
                      'email': targetEmail,
                      'jerseyNumber': jerseyController.text.trim(),
                      'position': positionController.text.trim(),
                      'photoUrl': imageUrl,
                      'role': 'user',
                      'mustChangePassword': true, // Your splash.dart routing checks this flag
                    });

                    if (context.mounted) {
                      setState(() => _selectedImage = null);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Player added successfully to Auth and Firestore!"), backgroundColor: Colors.green)
                      );
                    }
                  } catch (firestoreError) {
                    debugPrint("Firestore Save Failure: $firestoreError");
                  }
                }

                // Close out uploading tracking state layers safely
                setDialogState(() => _isUploading = false);
                if (mounted) setState(() => _isUploading = false);
              },
              child: _isUploading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text("Create"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Volleyball Squad"),
        backgroundColor: Colors.orange,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddPlayerDialog,
        backgroundColor: Colors.orange,
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'user')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Something went wrong"));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No players added yet."));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              var data = doc.data() as Map<String, dynamic>;

              return Card(
                elevation: 4,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Container(
                        width: 70, height: 70,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(10),
                          image: data['photoUrl'] != null
                              ? DecorationImage(image: NetworkImage(data['photoUrl']), fit: BoxFit.cover)
                              : null,
                        ),
                        child: data['photoUrl'] == null ? const Icon(Icons.person, size: 40) : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                data['name'] ?? 'N/A',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  data['mustChangePassword'] == true
                                      ? Icons.lock_reset
                                      : Icons.verified_user,
                                  size: 16,
                                  color: data['mustChangePassword'] == true ? Colors.red : Colors.green,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  data['mustChangePassword'] == true
                                      ? "First Login Pending"
                                      : "Account Verified",
                                  style: TextStyle(
                                    color: data['mustChangePassword'] == true ? Colors.red : Colors.green,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                            onPressed: () => _showEditPlayerDialog(data, doc.id),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                            onPressed: () => _deletePlayer(doc.id),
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