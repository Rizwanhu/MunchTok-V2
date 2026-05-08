// import 'package:flutter/material.dart';
//
// import '../models/app_role.dart';
// import '../services/app_prefs.dart';
//
// class RoleSelectScreen extends StatefulWidget {
//   const RoleSelectScreen({super.key});
//
//   @override
//   State<RoleSelectScreen> createState() => _RoleSelectScreenState();
// }
//
// class _RoleSelectScreenState extends State<RoleSelectScreen> {
//   AppRole? _role;
//   bool _busy = false;
//
//   Future<void> _continue() async {
//     final role = _role;
//     if (role == null) return;
//     setState(() => _busy = true);
//     try {
//       await AppPrefs.setRole(role);
//       if (!mounted) return;
//       Navigator.of(context).pop(true);
//     } finally {
//       if (mounted) setState(() => _busy = false);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Choose your role')),
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           children: [
//             const SizedBox(height: 8),
//             Text(
//               'You can demo both flows in the same app.',
//               style: Theme.of(context).textTheme.bodyMedium,
//             ),
//             const SizedBox(height: 16),
//             _RoleCard(
//               title: 'Customer',
//               subtitle: 'Discover dishes, add to cart, track delivery.',
//               icon: Icons.fastfood,
//               selected: _role == AppRole.customer,
//               onTap: () => setState(() => _role = AppRole.customer),
//             ),
//             const SizedBox(height: 12),
//             _RoleCard(
//               title: 'Owner',
//               subtitle: 'Manage orders, update statuses, add menu items.',
//               icon: Icons.storefront,
//               selected: _role == AppRole.owner,
//               onTap: () => setState(() => _role = AppRole.owner),
//             ),
//             const Spacer(),
//             SizedBox(
//               width: double.infinity,
//               height: 48,
//               child: FilledButton(
//                 onPressed: (_role == null || _busy) ? null : _continue,
//                 child: _busy
//                     ? const SizedBox(
//                         height: 18,
//                         width: 18,
//                         child: CircularProgressIndicator(strokeWidth: 2),
//                       )
//                     : const Text('Continue'),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _RoleCard extends StatelessWidget {
//   const _RoleCard({
//     required this.title,
//     required this.subtitle,
//     required this.icon,
//     required this.selected,
//     required this.onTap,
//   });
//
//   final String title;
//   final String subtitle;
//   final IconData icon;
//   final bool selected;
//   final VoidCallback onTap;
//
//   @override
//   Widget build(BuildContext context) {
//     final cs = Theme.of(context).colorScheme;
//     return Material(
//       color: selected ? cs.primaryContainer : cs.surfaceContainerHighest,
//       borderRadius: BorderRadius.circular(16),
//       child: InkWell(
//         borderRadius: BorderRadius.circular(16),
//         onTap: onTap,
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Row(
//             children: [
//               CircleAvatar(
//                 backgroundColor: selected ? cs.primary : cs.surface,
//                 foregroundColor: selected ? cs.onPrimary : cs.onSurface,
//                 child: Icon(icon),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(title, style: Theme.of(context).textTheme.titleMedium),
//                     const SizedBox(height: 4),
//                     Text(
//                       subtitle,
//                       style: Theme.of(context).textTheme.bodyMedium,
//                     ),
//                   ],
//                 ),
//               ),
//               if (selected) Icon(Icons.check_circle, color: cs.primary),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
