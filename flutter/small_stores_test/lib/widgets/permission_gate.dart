import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_provider.dart';

enum AppPermission { add, edit, delete, viewAdmin, manageUsers }

/// يعرض المحتوى حسب صلاحيات دور المستخدم.
///
/// | الدور | الصلاحيات |
/// | --- | --- |
/// | `admin` | `add`, `edit`, `delete`, `viewAdmin`, `manageUsers` |
/// | `store_owner` | `add`, `edit`, `delete` للعناصر التي يملكها |
/// | `viewer`, `user`, `null` أو أي دور آخر | بلا صلاحيات |
///
/// تتحقق الشاشة من ملكية كل عنصر قبل عرض إجراء خاص به.
class PermissionGate extends ConsumerWidget {
  const PermissionGate({
    super.key,
    required this.permission,
    required this.child,
    this.fallback,
  });

  final AppPermission permission;
  final Widget child;
  final Widget? fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).asData?.value.role;
    return _hasPermission(role, permission)
        ? child
        : fallback ?? const SizedBox.shrink();
  }
}

bool _hasPermission(String? role, AppPermission permission) => switch (role) {
  'admin' => true,
  'store_owner' => const {
    AppPermission.add,
    AppPermission.edit,
    AppPermission.delete,
  }.contains(permission),
  _ => false,
};
