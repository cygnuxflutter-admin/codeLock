import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/field_look.dart';
import 'package:flutter/material.dart';

/// Searches the vault, and switches between grid and list.
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({
    Key? key,
    required this.searchController,
    required this.searchQuery,
    required this.isGridView,
    required this.onSearchChanged,
    required this.onToggleView,
  }) : super(key: key);

  final TextEditingController searchController;
  final String searchQuery;
  final bool isGridView;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<bool> onToggleView;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Search Input
        Expanded(
          child: Container(
            height: FieldLook.height,
            decoration: BoxDecoration(
              color: CodeLockColor.glassBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: CodeLockColor.glassBorder,
                width: 1,
              ),
            ),
            child: TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              style: TextStyle(color: CodeLockColor.white, fontSize: 15),
              decoration: InputDecoration(
                hintText: "Search your vault",
                hintStyle: TextStyle(
                  color: CodeLockColor.hinttext,
                  fontSize: 15,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: CodeLockColor.white.withOpacity(0.5),
                  size: 20,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear_rounded,
                          size: 18,
                          color: CodeLockColor.white.withOpacity(0.6),
                        ),
                        onPressed: () {
                          searchController.clear();
                          onSearchChanged("");
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Single Grid / List Toggle Button
        Container(
          width: FieldLook.height,
          height: FieldLook.height,
          decoration: BoxDecoration(
            color: CodeLockColor.glassBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: CodeLockColor.glassBorder,
              width: 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                detectOnTap();
                onToggleView(!isGridView);
              },
              child: Center(
                child: Icon(
                  isGridView
                      ? Icons.view_agenda_outlined
                      : Icons.grid_view_rounded,
                  size: 22,
                  color: CodeLockColor.infoText,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
