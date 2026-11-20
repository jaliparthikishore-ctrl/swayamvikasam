import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/issue_list_screen.dart';
import 'screens/issue_detail_screen.dart';
import 'screens/add_issue_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/comments_screen.dart';

void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(PublicIssuesApp());
}

class PublicIssuesApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Public Issues App',
      theme: ThemeData(primarySwatch: Colors.blue),
      initialRoute: '/login',
      routes: {
        '/login': (context) => LoginScreen(),
        '/register': (context) => RegisterScreen(),
        '/home': (context) => HomeScreen(),
        '/issues': (context) => IssueListScreen(),
        '/issueDetail': (context) => IssueDetailScreen(),
        '/addIssue': (context) => AddIssueScreen(),
        '/profile': (context) => ProfileScreen(),
        '/comments': (context) => CommentsScreen(),
      },
    );
  }
}
