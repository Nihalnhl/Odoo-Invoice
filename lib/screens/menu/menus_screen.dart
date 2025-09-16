// import 'package:flutter/material.dart';
// import '../services/odoo_api_service.dart';
//
// class MenusScreen extends StatefulWidget {
//   const MenusScreen({Key? key}) : super(key: key);
//
//   @override
//   State<MenusScreen> createState() => _MenusScreenState();
// }
//
// class _MenusScreenState extends State<MenusScreen> {
//   final OdooApiService _apiService = OdooApiService();
//   final TextEditingController _searchController = TextEditingController();
//   List<Map<String, dynamic>> _menus = [];
//   List<Map<String, dynamic>> _filteredMenus = [];
//   bool _isLoading = true;
//   String _error = '';
//
//   @override
//   void initState() {
//     super.initState();
//     _loadMenus();
//     _searchController.addListener(_filterMenus);
//   }
//
//   @override
//   void dispose() {
//     _searchController.dispose();
//     super.dispose();
//   }
//
//   Future<void> _loadMenus() async {
//     try {
//       setState(() {
//         _isLoading = true;
//         _error = '';
//       });
//
//       final menus = await _apiService.getMenuItems(limit: 200);
//       setState(() {
//         _menus = menus;
//         _filteredMenus = menus;
//         _isLoading = false;
//       });
//     } catch (e) {
//       setState(() {
//         _error = e.toString();
//         _isLoading = false;
//       });
//     }
//   }
//
//   void _filterMenus() {
//     final query = _searchController.text.toLowerCase();
//     setState(() {
//       _filteredMenus = _menus.where((menu) {
//         final name = menu['name']?.toString().toLowerCase() ?? '';
//         return name.contains(query);
//       }).toList();
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Odoo Menus'),
//         backgroundColor: Theme.of(context).primaryColor,
//         foregroundColor: Colors.white,
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.refresh),
//             onPressed: _loadMenus,
//           ),
//         ],
//       ),
//       body: Column(
//         children: [
//           // Search Bar
//           Container(
//             padding: const EdgeInsets.all(16),
//             child: TextField(
//               controller: _searchController,
//               decoration: InputDecoration(
//                 hintText: 'Search menus...',
//                 prefixIcon: const Icon(Icons.search),
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 filled: true,
//                 fillColor: Colors.grey.shade50,
//               ),
//             ),
//           ),
//
//           // Content
//           Expanded(
//             child: _isLoading
//                 ? const Center(child: CircularProgressIndicator())
//                 : _error.isNotEmpty
//                     ? Center(
//                         child: Column(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             Icon(
//                               Icons.error_outline,
//                               size: 64,
//                               color: Colors.red.shade300,
//                             ),
//                             const SizedBox(height: 16),
//                             Text(
//                               'Error loading menus',
//                               style: TextStyle(
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.bold,
//                                 color: Colors.grey.shade700,
//                               ),
//                             ),
//                             const SizedBox(height: 8),
//                             Text(
//                               _error,
//                               textAlign: TextAlign.center,
//                               style: TextStyle(color: Colors.grey.shade600),
//                             ),
//                             const SizedBox(height: 16),
//                             ElevatedButton(
//                               onPressed: _loadMenus,
//                               child: const Text('Retry'),
//                             ),
//                           ],
//                         ),
//                       )
//                     : _filteredMenus.isEmpty
//                         ? Center(
//                             child: Column(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               children: [
//                                 Icon(
//                                   Icons.menu_book_outlined,
//                                   size: 64,
//                                   color: Colors.grey.shade400,
//                                 ),
//                                 const SizedBox(height: 16),
//                                 Text(
//                                   'No menus found',
//                                   style: TextStyle(
//                                     fontSize: 18,
//                                     fontWeight: FontWeight.bold,
//                                     color: Colors.grey.shade600,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           )
//                         : RefreshIndicator(
//                             onRefresh: _loadMenus,
//                             child: ListView.builder(
//                               padding: const EdgeInsets.symmetric(horizontal: 16),
//                               itemCount: _filteredMenus.length,
//                               itemBuilder: (context, index) {
//                                 final menu = _filteredMenus[index];
//                                 return _buildMenuCard(menu);
//                               },
//                             ),
//                           ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildMenuCard(Map<String, dynamic> menu) {
//     final hasParent = menu['parent_id'] != null && menu['parent_id'] != false;
//     final parentName = hasParent && menu['parent_id'] is List
//         ? menu['parent_id'][1]?.toString() ?? ''
//         : '';
//
//     return Card(
//       margin: const EdgeInsets.only(bottom: 12),
//       elevation: 2,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: ListTile(
//         contentPadding: const EdgeInsets.all(16),
//         leading: Container(
//           width: 50,
//           height: 50,
//           decoration: BoxDecoration(
//             color: Theme.of(context).primaryColor.withOpacity(0.1),
//             borderRadius: BorderRadius.circular(25),
//           ),
//           child: Icon(
//             _getMenuIcon(menu['web_icon']?.toString()),
//             color: Theme.of(context).primaryColor,
//             size: 24,
//           ),
//         ),
//         title: Text(
//           menu['name']?.toString() ?? 'Unknown Menu',
//           style: const TextStyle(
//             fontWeight: FontWeight.w600,
//             fontSize: 16,
//           ),
//         ),
//         subtitle: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             if (hasParent && parentName.isNotEmpty)
//               Padding(
//                 padding: const EdgeInsets.only(top: 4),
//                 child: Row(
//                   children: [
//                     Icon(Icons.folder, size: 14, color: Colors.grey.shade600),
//                     const SizedBox(width: 4),
//                     Expanded(
//                       child: Text(
//                         'Parent: $parentName',
//                         style: TextStyle(
//                           color: Colors.grey.shade600,
//                           fontSize: 12,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             Padding(
//               padding: const EdgeInsets.only(top: 4),
//               child: Row(
//                 children: [
//                   Icon(Icons.sort, size: 14, color: Colors.grey.shade600),
//                   const SizedBox(width: 4),
//                   Text(
//                     'Sequence: ${menu['sequence'] ?? 'N/A'}',
//                     style: TextStyle(
//                       color: Colors.grey.shade600,
//                       fontSize: 12,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//         trailing: Icon(
//           Icons.arrow_forward_ios,
//           size: 16,
//           color: Colors.grey.shade400,
//         ),
//         onTap: () {
//           _showMenuDetails(menu);
//         },
//       ),
//     );
//   }
//
//   IconData _getMenuIcon(String? webIcon) {
//     if (webIcon == null || webIcon.isEmpty) {
//       return Icons.menu;
//     }
//
//     // Map common Odoo web icons to Material icons
//     final iconMap = {
//       'fa-dashboard': Icons.dashboard,
//       'fa-users': Icons.people,
//       'fa-shopping-cart': Icons.shopping_cart,
//       'fa-money': Icons.attach_money,
//       'fa-cog': Icons.settings,
//       'fa-file-text-o': Icons.description,
//       'fa-calendar': Icons.calendar_today,
//       'fa-envelope': Icons.email,
//       'fa-phone': Icons.phone,
//       'fa-home': Icons.home,
//       'fa-building': Icons.business,
//       'fa-truck': Icons.local_shipping,
//       'fa-wrench': Icons.build,
//       'fa-chart-bar': Icons.bar_chart,
//       'fa-list': Icons.list,
//       'fa-folder': Icons.folder,
//     };
//
//     return iconMap[webIcon] ?? Icons.menu;
//   }
//
//   void _showMenuDetails(Map<String, dynamic> menu) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       builder: (context) => Container(
//         height: MediaQuery.of(context).size.height * 0.6,
//         decoration: const BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//         ),
//         child: Column(
//           children: [
//             Container(
//               width: 40,
//               height: 4,
//               margin: const EdgeInsets.symmetric(vertical: 12),
//               decoration: BoxDecoration(
//                 color: Colors.grey.shade300,
//                 borderRadius: BorderRadius.circular(2),
//               ),
//             ),
//             Expanded(
//               child: Padding(
//                 padding: const EdgeInsets.all(20),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(
//                       children: [
//                         Container(
//                           width: 60,
//                           height: 60,
//                           decoration: BoxDecoration(
//                             color: Theme.of(context).primaryColor.withOpacity(0.1),
//                             borderRadius: BorderRadius.circular(30),
//                           ),
//                           child: Icon(
//                             _getMenuIcon(menu['web_icon']?.toString()),
//                             color: Theme.of(context).primaryColor,
//                             size: 30,
//                           ),
//                         ),
//                         const SizedBox(width: 16),
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 menu['name']?.toString() ?? 'Unknown Menu',
//                                 style: const TextStyle(
//                                   fontSize: 20,
//                                   fontWeight: FontWeight.bold,
//                                 ),
//                               ),
//                               Text(
//                                 'Menu ID: ${menu['id']}',
//                                 style: TextStyle(
//                                   color: Colors.grey.shade600,
//                                   fontSize: 14,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 24),
//                     const Text(
//                       'Menu Information',
//                       style: TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//                     _buildDetailRow(Icons.folder, 'Parent Menu',
//                         menu['parent_id'] is List ? menu['parent_id'][1] : 'Root Menu'),
//                     _buildDetailRow(Icons.sort, 'Sequence', menu['sequence']),
//                     _buildDetailRow(Icons.web, 'Web Icon', menu['web_icon']),
//                     _buildDetailRow(Icons.play_arrow, 'Action', menu['action']),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildDetailRow(IconData icon, String label, dynamic value) {
//     if (value == null || value == false) {
//       return const SizedBox.shrink();
//     }
//
//     String displayValue = value.toString();
//     if (displayValue.isEmpty || displayValue == 'false') {
//       return const SizedBox.shrink();
//     }
//
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Icon(icon, size: 20, color: Colors.grey.shade600),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   label,
//                   style: TextStyle(
//                     color: Colors.grey.shade600,
//                     fontSize: 12,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//                 const SizedBox(height: 2),
//                 Text(
//                   displayValue,
//                   style: const TextStyle(
//                     fontSize: 14,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
