import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/safebunk_store.dart';
import 'home_screen.dart';
import 'insights_screen.dart';
import 'notes_screen.dart';
import 'subjects_screen.dart';
import 'timetable_screen.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  static const List<Widget> _pages = [
    HomeScreen(),
    SubjectsScreen(),
    TimetableScreen(),
    NotesScreen(),
    InsightsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final store = context.watch<SafeBunkStore>();
    if (store.isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 14),
              Text(
                'Loading SafeBunk...',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: store.selectedNavIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: store.selectedNavIndex,
        onDestinationSelected: store.setNavIndex,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Subjects',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_view_week_outlined),
            selectedIcon: Icon(Icons.calendar_view_week_rounded),
            label: 'Timetable',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            selectedIcon: Icon(Icons.edit_note_rounded),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Insights',
          ),
        ],
      ),
    );
  }
}
