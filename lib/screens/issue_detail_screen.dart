import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class IssueDetailScreen extends StatefulWidget {
  const IssueDetailScreen({Key? key}) : super(key: key);

  @override
  State<IssueDetailScreen> createState() =>
      _IssueDetailScreenState();
}

class _IssueDetailScreenState
    extends State<IssueDetailScreen> {
  final TextEditingController _commentController =
  TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _addComment(String issueId) async {
    if (_commentController.text.trim().isEmpty) {
      return;
    }

    String userId =
        FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance
        .collection('issues')
        .doc(issueId)
        .collection('comments')
        .add({
      'issue_Id': issueId,
      'user_id': userId,
      'comment_text':
      _commentController.text.trim(),
      'created_at':
      FieldValue.serverTimestamp(),
    });

    _commentController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final String issueId =
    ModalRoute.of(context)!
        .settings
        .arguments as String;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.purple,
        centerTitle: true,
        toolbarHeight: 70,
        title: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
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
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('issues')
            .doc(issueId)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(
              child: Text('Issue not found'),
            );
          }

          final issue =
          snapshot.data!.data()
          as Map<String, dynamic>;

          return SingleChildScrollView(
            padding:
            const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                const Text(
                  "Issue Details",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                Text(
                  issue['title'] ?? '',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  issue['description'] ?? '',
                  style: const TextStyle(
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 25),

                const Divider(),

                const Text(
                  "History",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore
                      .instance
                      .collection('issues')
                      .doc(issueId)
                      .collection('comments')
                      .orderBy(
                    'created_at',
                    descending: true,
                  )
                      .snapshots(),
                  builder: (
                      context,
                      commentSnapshot,
                      ) {
                    if (commentSnapshot
                        .connectionState ==
                        ConnectionState
                            .waiting) {
                      return const Center(
                        child:
                        CircularProgressIndicator(),
                      );
                    }

                    if (!commentSnapshot
                        .hasData ||
                        commentSnapshot
                            .data!
                            .docs
                            .isEmpty) {
                      return const Padding(
                        padding:
                        EdgeInsets.all(8),
                        child: Text(
                          "No comments available",
                        ),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics:
                      const NeverScrollableScrollPhysics(),
                      itemCount:
                      commentSnapshot
                          .data!
                          .docs
                          .length,
                      itemBuilder:
                          (context, index) {
                        final comment =
                        commentSnapshot
                            .data!
                            .docs[index];

                        final data =
                        comment.data()
                        as Map<
                            String,
                            dynamic
                        >;

                        return FutureBuilder<
                            DocumentSnapshot>(
                          future:
                          FirebaseFirestore
                              .instance
                              .collection(
                            'users',
                          )
                              .doc(
                            data['user_id'],
                          )
                              .get(),
                          builder: (
                              context,
                              userSnapshot,
                              ) {
                            String userName =
                                "Unknown User";

                            if (userSnapshot
                                .hasData &&
                                userSnapshot
                                    .data!
                                    .exists) {
                              final userData =
                              userSnapshot
                                  .data!
                                  .data()
                              as Map<
                                  String,
                                  dynamic
                              >;

                              userName =
                                  userData['name'] ??
                                      userData['userName'] ??
                                      "Unknown User";
                            }

                            String
                            formattedDate = "";

                            if (data['created_at'] !=
                                null) {
                              Timestamp
                              timestamp =
                              data['created_at'];

                              formattedDate =
                                  DateFormat(
                                    'dd-MMM-yyyy hh:mm a',
                                  ).format(
                                    timestamp
                                        .toDate(),
                                  );
                            }

                            return Card(
                              margin:
                              const EdgeInsets.symmetric(
                                vertical:
                                5,
                              ),
                              shape:
                              RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(
                                  10,
                                ),
                              ),
                              child: Padding(
                                padding:
                                const EdgeInsets.all(
                                  12,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment
                                      .start,
                                  children: [
                                    Row(
                                      children: [
                                        const CircleAvatar(
                                          child: Icon(
                                            Icons
                                                .person,
                                          ),
                                        ),

                                        const SizedBox(
                                          width:
                                          10,
                                        ),

                                        Expanded(
                                          child: Text(
                                            userName,
                                            style: const TextStyle(
                                              fontWeight:
                                              FontWeight.bold,
                                              fontSize:
                                              15,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(
                                      height:
                                      10,
                                    ),

                                    Text(
                                      data['comment_text'] ??
                                          '',
                                      style:
                                      const TextStyle(
                                        fontSize:
                                        14,
                                      ),
                                    ),

                                    const SizedBox(
                                      height:
                                      10,
                                    ),

                                    Align(
                                      alignment:
                                      Alignment
                                          .centerRight,
                                      child: Text(
                                        formattedDate,
                                        style: TextStyle(
                                          color:
                                          Colors.grey[600],
                                          fontSize:
                                          12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),

                const SizedBox(height: 20),

                const Text(
                  "Add Comment",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller:
                  _commentController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText:
                    'Enter your comment',
                    border:
                    OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(
                        10,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  child:
                  ElevatedButton.icon(
                    onPressed:
                        () => _addComment(
                      issueId,
                    ),
                    icon: const Icon(
                      Icons.send,
                    ),
                    label: const Text(
                      "Submit Comment",
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}