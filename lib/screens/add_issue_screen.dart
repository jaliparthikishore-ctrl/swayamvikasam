import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:speech_to_text/speech_to_text.dart'; // ADDED

class AddIssueScreen extends StatefulWidget {
  const AddIssueScreen({super.key});

  @override
  State<AddIssueScreen> createState() => _AddIssueScreenState();
}

class _AddIssueScreenState extends State<AddIssueScreen> {
  String? _selectedIssue;
  final _descController = TextEditingController();

  // CHANGED: real fields instead of getters that always returned null
  Map<String, dynamic>? _userData;
  double? _currentLatitude; // TODO: fill using the geolocator package
  double? _currentLongitude;

  // ADDED: speech-to-text state
  final SpeechToText _speech = SpeechToText();
  bool _speechAvailable = false;
  bool _listening = false;
  String _baseText = '';
  String _localeId = 'te_IN'; // Telugu by default; switch to 'en_IN' for English

  @override
  void initState() {
    super.initState();
    _loadUserData(); // CHANGED: this was never called before
    _initSpeech(); // ADDED
  }

  // CHANGED: now stores the data in _userData (before, it was a local variable)
  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('User not logged in');
      return;
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (mounted) setState(() => _userData = userDoc.data());
  }

  // ---------------- ADDED: speech methods ----------------

  Future<void> _initSpeech() async {
    final ok = await _speech.initialize(
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') && mounted) {
          setState(() => _listening = false);
        }
      },
      onError: (error) {
        if (!mounted) return;
        setState(() => _listening = false);
        _showMessage('Speech error: ${error.errorMsg}');
      },
    );
    if (mounted) setState(() => _speechAvailable = ok);
  }

  Future<void> _toggleListening() async {
    if (!_speechAvailable) {
      _showMessage('Speech recognition unavailable. Check mic permission.');
      return;
    }

    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }

    _baseText = _descController.text.trim();
    setState(() => _listening = true);

    await _speech.listen(
      onResult: (result) {
        final spoken = result.recognizedWords;
        final text = _baseText.isEmpty ? spoken : '$_baseText $spoken';
        _descController.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      },
      localeId: _localeId,
      listenFor: const Duration(minutes: 2),
      pauseFor: const Duration(seconds: 4),
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
        cancelOnError: true,
      ),
    );
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // -------------------------------------------------------

  Future<void> _submitIssue() async {
    if (_selectedIssue == null) {
      _showMessage('Please select an issue title');
      return;
    }

    if (_listening) await _speech.stop(); // ADDED: stop mic before submitting

    final docRef = FirebaseFirestore.instance.collection('issues').doc();

    await docRef.set({
      'issue_id': docRef.id,
      'title': _selectedIssue,
      'description': _descController.text.trim(),
      // Fetch from user profile
      'village': _userData?['village'] ?? '',
      'mandal': _userData?['mandal'] ?? '',
      'district': _userData?['district'] ?? '',

      // Fixed value
      'severity': 'High',
      'status': 'Open',

      'latitude': _currentLatitude,
      'longitude': _currentLongitude,

      'user_id': FirebaseAuth.instance.currentUser?.uid,

      'created_at': Timestamp.now(),
      'updated_at': Timestamp.now(),
    });

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _speech.cancel(); // ADDED
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
      body: SingleChildScrollView( // CHANGED: so the keyboard doesn't overflow
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text(
                "Report Issue",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Dropdown populated from Firestore collection 'dropdown_issues'
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('dropdown_issues')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('Error loading issue options');
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                List<DropdownMenuItem<String>> issueItems = [];
                final docs = snapshot.data?.docs ?? [];

                for (var doc in docs) {
                  final data = doc.data() as Map<String, dynamic>?;
                  final issueValue = data?['issue']?.toString();
                  if (issueValue != null && issueValue.isNotEmpty) {
                    issueItems.add(
                      DropdownMenuItem(
                        value: issueValue,
                        child: Text(issueValue),
                      ),
                    );
                  }
                }

                return DropdownButtonFormField<String>(
                  value: _selectedIssue,
                  hint: const Text("Select Issue"),
                  items: issueItems,
                  onChanged: (newValue) {
                    setState(() {
                      _selectedIssue = newValue;
                    });
                  },
                  decoration: const InputDecoration(
                    labelText: "Issue",
                  ),
                );
              },
            ),

            const SizedBox(height: 10),

            // ADDED: language choice for voice input
            Row(
              children: [
                const Text('Voice language: '),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('తెలుగు'),
                  selected: _localeId == 'te_IN',
                  onSelected: _listening
                      ? null
                      : (_) => setState(() => _localeId = 'te_IN'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('English'),
                  selected: _localeId == 'en_IN',
                  onSelected: _listening
                      ? null
                      : (_) => setState(() => _localeId = 'en_IN'),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // CHANGED: multi-line field with a mic button
            TextField(
              controller: _descController,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: "Description",
                border: const OutlineInputBorder(),
                helperText:
                _listening ? 'Listening... tap the mic to stop' : null,
                suffixIcon: IconButton(
                  tooltip: _listening ? 'Stop recording' : 'Record issue',
                  icon: Icon(_listening ? Icons.mic : Icons.mic_none),
                  color: _listening ? Colors.red : Colors.purple,
                  onPressed: _toggleListening,
                ),
              ),
            ),

            const SizedBox(height: 20),

            Center(
              child: ElevatedButton(
                onPressed: _submitIssue,
                child: const Text("Submit"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
