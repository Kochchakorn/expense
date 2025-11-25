import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

// Import mock services for web testing
import 'services/mock_auth_service.dart';
import 'screens/mock_login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/wallets_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/profile_screen.dart';

// Simple web version without Firebase for testing

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MockAuthProvider()),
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
    final auth = Provider.of<MockAuthProvider>(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: auth.user == null ? const MockLoginScreen() : const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeScreen(),
      const AddTransactionScreen(),
      const WalletsScreen(),
      const ReportsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'หน้าแรก'),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), label: 'เพิ่ม'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'กระเป๋า'),
          BottomNavigationBarItem(icon: Icon(Icons.pie_chart), label: 'รายงาน'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'โปรไฟล์'),
        ],
      ),
      floatingActionButton: _index == 1 ? null : FloatingActionButton(
        onPressed: () => setState(() => _index = 1),
        child: const Icon(Icons.add),
      ),
    );
  }
}