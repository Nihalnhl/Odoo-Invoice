// import 'package:billingapp/screens/main_app_screen.dart';
// import 'package:flutter/material.dart';
// import '../../widgets/navigation_bar.dart';
// import '../menu/menus_screen.dart';
// import '../customers/customers_screen.dart';
// import '../CreditNotes/credit_notes_screen.dart';
// import '../product/products_screen.dart';
// import '../dashboard/dashboard_screen.dart';
//
// class MainNavigationScreen extends StatefulWidget {
//   const MainNavigationScreen({Key? key}) : super(key: key);
//
//   @override
//   State<MainNavigationScreen> createState() => _MainNavigationScreenState();
// }
//
// class _MainNavigationScreenState extends State<MainNavigationScreen> {
//   int _currentIndex = 0;
//
//   final List<Widget> _screens = [
//     const MainAppScreen(),
//     // const MenusScreen(),
//     const CustomersScreen(),
//     const CreditNotesScreen(),
//     const ProductsScreen(),
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: IndexedStack(
//         index: _currentIndex,
//         children: _screens,
//       ),
//       bottomNavigationBar: AppNavigationBar(
//         currentIndex: _currentIndex,
//         onTap: (index) {
//           setState(() {
//             _currentIndex = index;
//           });
//         },
//       ),
//     );
//   }
// }
