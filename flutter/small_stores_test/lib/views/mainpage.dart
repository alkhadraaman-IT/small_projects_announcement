import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'announcement.dart';
import 'announcementdata.dart';
import 'drawer.dart';
import 'home.dart';
import '../models/usermodel.dart';
import '../providers/auth_provider.dart';
import 'statistics.dart';
import '../core/theme/style.dart';import '../core/constants/variables.dart';
import '../widgets/permission_gate.dart';

enum _MainTab {
  statistics(Icons.group),
  announcementData(Icons.storefront_rounded),
  home(Icons.home),
  announcements(Icons.campaign);

  const _MainTab(this.icon);

  final IconData icon;

  Widget buildPage(User user) => switch (this) {
    statistics => Statistics(),
    announcementData => AnnouncementData(user: user),
    home => Home(user: user),
    announcements => AnnouncementScreen(user: user),
  };
}

const _ownerTabs = [
  _MainTab.announcementData,
  _MainTab.home,
  _MainTab.announcements,
];

const _tabsByUserType = {
  0: [_MainTab.statistics, _MainTab.home, _MainTab.announcements],
  1: _ownerTabs,
  // TODO: viewer starts on AnnouncementScreen — investigate
  // whether intentional in a later phase
  2: [_MainTab.home, _MainTab.announcements],
};

class MainPage extends ConsumerStatefulWidget {
  const MainPage({super.key, required this.user});

  final User user;

  @override
  ConsumerState<MainPage> createState() => _MainPageState();
}

class _MainPageState extends ConsumerState<MainPage> {
  int _selectedIndex = 1;
  @override
  Widget build(BuildContext context) {
    ref.watch(authProvider);
    final tabs = _tabsByUserType[widget.user.type] ?? _ownerTabs;
    if (!tabs.contains(_MainTab.statistics)) {
      return _buildScaffold(tabs, visibleTabs: tabs);
    }

    return PermissionGate(
      permission: AppPermission.viewAdmin,
      fallback: Builder(
        builder:
            (_) => _buildScaffold(
              tabs,
              visibleTabs:
                  tabs.where((tab) => tab != _MainTab.statistics).toList(),
            ),
      ),
      child: Builder(builder: (_) => _buildScaffold(tabs, visibleTabs: tabs)),
    );
  }

  Widget _buildScaffold(
    List<_MainTab> tabs, {
    required List<_MainTab> visibleTabs,
  }) {
    final selectedTab = tabs[_selectedIndex];
    final selectedIndex = visibleTabs.indexOf(selectedTab);
    final visibleIndex =
        selectedIndex < 0 ? visibleTabs.indexOf(_MainTab.home) : selectedIndex;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: Image.asset('assets/images/img_5.png', height: 32, width: 32),
        ),
        title: Text(app_name, style: TextStyle(color: color_main)),
        centerTitle: true,
        actions: [
          Builder(
            builder:
                (context) => IconButton(
                  icon: const Icon(Icons.menu),
                  onPressed: () {
                    Scaffold.of(context).openDrawer();
                  },
                ),
          ),
        ],
      ),
      drawer: CustomDrawer(user: widget.user),
      body: visibleTabs[visibleIndex].buildPage(widget.user),
      bottomNavigationBar: CurvedNavigationBar(
        key: ValueKey(visibleTabs.length),
        backgroundColor: Colors.transparent,
        color: color_main,
        buttonBackgroundColor: color_main,
        height: 60,
        index: visibleIndex,
        items: [
          for (final tab in visibleTabs)
            Icon(tab.icon, size: 30, color: Colors.white),
        ],
        animationCurve: Curves.easeInOut,
        animationDuration: const Duration(milliseconds: 300),
        onTap: (index) {
          setState(() {
            _selectedIndex = tabs.indexOf(visibleTabs[index]);
          });
        },
      ),
    );
  }
}
