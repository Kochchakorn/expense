import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

// Import Firebase services
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/simple_wallets_screen.dart';
import 'screens/simple_reports_screen.dart';
import 'screens/profile_screen.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Thai locale for date formatting
  await initializeDateFormatting('th', null);
  
  // Configure system UI for better performance
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));
  
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
    // Continue running app even if Firebase fails
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp(
        title: 'บันทึกรายรับรายจ่าย',
        theme: ThemeData(
          useMaterial3: true,
          textTheme: GoogleFonts.kanitTextTheme(),
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          scaffoldBackgroundColor: Colors.grey[50],
        ),
        home: const RootRouter(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class RootRouter extends StatelessWidget {
  const RootRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: auth.user == null ? const LoginScreen() : const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentPage = 0;
  
  // แบบโง่ๆ เก็บชื่อหน้าเป็น String
  String _currentTitle = 'หน้าหลัก';

  @override
  Widget build(BuildContext context) {
    // เก็บหน้าต่างๆ แบบง่ายๆ
    Widget currentScreen;
    
    if (_currentPage == 0) {
      currentScreen = const HomeScreen();
      _currentTitle = 'หน้าหลัก';
    } else if (_currentPage == 1) {
      currentScreen = const AddTransactionScreen();
      _currentTitle = 'เพิ่มรายการ';
    } else if (_currentPage == 2) {
      currentScreen = const WalletsScreen();
      _currentTitle = 'กระเป๋าเงิน';
    } else if (_currentPage == 3) {
      currentScreen = const ReportsScreen();
      _currentTitle = 'รายงาน';
    } else {
      currentScreen = const ProfileScreen();
      _currentTitle = 'โปรไฟล์';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentTitle),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Header แบบง่ายๆ
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.teal,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(
                    Icons.account_balance_wallet,
                    color: Colors.white,
                    size: 40,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'บันทึกรายรับรายจ่าย',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'จัดการเงินง่ายๆ',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            
            // เมนูแบบโง่ๆ
            ListTile(
              leading: const Icon(Icons.home, color: Colors.teal),
              title: const Text('หน้าหลัก'),
              selected: _currentPage == 0,
              onTap: () {
                setState(() {
                  _currentPage = 0;
                });
                Navigator.pop(context);
              },
            ),
            
            ListTile(
              leading: const Icon(Icons.add_circle_outline, color: Colors.green),
              title: const Text('เพิ่มรายการ'),
              selected: _currentPage == 1,
              onTap: () {
                setState(() {
                  _currentPage = 1;
                });
                Navigator.pop(context);
              },
            ),
            
            ListTile(
              leading: const Icon(Icons.account_balance_wallet, color: Colors.blue),
              title: const Text('กระเป๋าเงิน'),
              selected: _currentPage == 2,
              onTap: () {
                setState(() {
                  _currentPage = 2;
                });
                Navigator.pop(context);
              },
            ),
            
            ListTile(
              leading: const Icon(Icons.pie_chart, color: Colors.orange),
              title: const Text('รายงาน'),
              selected: _currentPage == 3,
              onTap: () {
                setState(() {
                  _currentPage = 3;
                });
                Navigator.pop(context);
              },
            ),
            
            const Divider(),
            
            ListTile(
              leading: const Icon(Icons.person, color: Colors.purple),
              title: const Text('โปรไฟล์'),
              selected: _currentPage == 4,
              onTap: () {
                setState(() {
                  _currentPage = 4;
                });
                Navigator.pop(context);
              },
            ),
            
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('ออกจากระบบ'),
              onTap: () async {
                // โง่ๆ แบบนี้
                final auth = Provider.of<AuthProvider>(context, listen: false);
                await auth.signOut();
              },
            ),
          ],
        ),
      ),
      
      body: currentScreen,
      
      // ปุ่ม + ลอยแบบโง่ๆ
      floatingActionButton: _currentPage != 1 ? FloatingActionButton(
        onPressed: () {
          setState(() {
            _currentPage = 1; // ไปหน้าเพิ่มรายการ
          });
        },
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add, color: Colors.white),
      ) : null,
    );
  }
}
