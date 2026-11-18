import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:thoothu/core/router/app_routes.dart';
import 'package:thoothu/core/theme/app_colors.dart';

class MemoriesPage extends StatefulWidget {
  const MemoriesPage({super.key});

  @override
  State<MemoriesPage> createState() => _MemoriesPageState();
}

class _MemoriesPageState extends State<MemoriesPage> {
  int _selectedTab = 0; // 0: All, 1: Photos, 2: Notes

  final List<_MemoryItem> _items = const [
    _MemoryItem(
      type: _MemoryType.note,
      noteText: '“Every love story is beautiful, but ours is my favorite.” ❤️',
    ),
    _MemoryItem(
      type: _MemoryType.note,
      noteText: 'First coffee date ☕️ — November 14',
    ),
    _MemoryItem(
      type: _MemoryType.note,
      noteText: 'The day we promised each other forever 🍃',
    ),
    _MemoryItem(type: _MemoryType.note, noteText: 'Our walk under the stars ✨'),
  ];

  @override
  Widget build(BuildContext context) {
    final filteredItems = _items.where((item) {
      if (_selectedTab == 1) return item.type == _MemoryType.photo;
      if (_selectedTab == 2) return item.type == _MemoryType.note;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.parchment,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        title: const Text(
          'Memories',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            // Filter tabs: [All], [Photos], [Notes] matching UX design
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _FilterTab(
                    label: 'All',
                    isSelected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                  const SizedBox(width: 8),
                  _FilterTab(
                    label: 'Photos',
                    isSelected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                  const SizedBox(width: 8),
                  _FilterTab(
                    label: 'Notes',
                    isSelected: _selectedTab == 2,
                    onTap: () => setState(() => _selectedTab = 2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Memories Grid matching UX design
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.95,
                ),
                itemCount: filteredItems.length + 1,
                itemBuilder: (context, index) {
                  // Last tile: + Add Memory
                  if (index == filteredItems.length) {
                    return _AddMemoryTile(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Add a new memory or photo.'),
                          ),
                        );
                      },
                    );
                  }

                  final item = filteredItems[index];
                  return _MemoryTile(item: item);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.burgundy : AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.burgundy : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? AppColors.white : AppColors.muted,
          ),
        ),
      ),
    );
  }
}

enum _MemoryType { photo, note }

class _MemoryItem {
  const _MemoryItem({required this.type, this.noteText});

  final _MemoryType type;
  final String? noteText;
}

class _MemoryTile extends StatelessWidget {
  const _MemoryTile({required this.item});

  final _MemoryItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C5E2A34),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.favorite_rounded,
            color: AppColors.softRose,
            size: 26,
          ),
          const SizedBox(height: 8),
          Text(
            item.noteText ?? '',
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Georgia',
              fontStyle: FontStyle.italic,
              fontSize: 13,
              height: 1.4,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddMemoryTile extends StatelessWidget {
  const _AddMemoryTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF7F1EB),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.petal, width: 1.2),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, size: 30, color: AppColors.burgundy),
            SizedBox(height: 6),
            Text(
              'Add Memory',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.burgundy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
