import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/core/utils/extension.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/code_lock_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_swipe_action_cell/core/cell.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';

bool _isLocked(CatMainModel category, int count) =>
    ModuleAccess.isCategoryLocked(category.catId, hasRecords: count > 0);

/// The title above the categories, with the button for a new one.
class CategoriesHeader extends StatelessWidget {
  const CategoriesHeader({
    Key? key,
    required this.count,
    required this.onCreateCategory,
  }) : super(key: key);

  final int count;
  final VoidCallback onCreateCategory;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  "Categories",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: CodeLockColor.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: CodeLockColor.glassBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: CodeLockColor.glassBorder,
                    width: 1,
                  ),
                ),
                child: Text(
                  "${count}",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: CodeLockColor.accentVibrant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onCreateCategory,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  CodeLockColor.accentGradientStart,
                  CodeLockColor.accentGradientEnd,
                ],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: Colors.white,
                ),
                SizedBox(width: 4),
                Text(
                  "New Category",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The categories as tiles. A long press deletes one.
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    Key? key,
    required this.controller,
    required this.categories,
    required this.firstKey,
    required this.horizontalPad,
    required this.width,
    required this.onOpen,
    required this.onDelete,
  }) : super(key: key);

  final HomeScreenController controller;
  final List<CatMainModel> categories;
  final GlobalKey firstKey;
  final double horizontalPad;
  final double width;
  final ValueChanged<CatMainModel> onOpen;
  final ValueChanged<CatMainModel> onDelete;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: EdgeInsets.only(
          left: horizontalPad, right: horizontalPad, bottom: 24),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: ResponsiveLayout.gridColumns(width),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          mainAxisExtent: ResponsiveLayout.gridCardExtent(width),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            CatMainModel catMain = categories[index];
            int count =
                controller.getTitleDataContain(catMain.catId.toString()).length;

            return GestureDetector(
              key: index == 0 ? firstKey : null,
              onTap: () => onOpen(catMain),
              onLongPress: () => onDelete(catMain),
              child: HomeGridContainer(
                isLocked: _isLocked(catMain, count),
                Label: catMain.catName.toString(),
                CountNo: count,
                imgId: catMain.imgId,
                MenuIcon: AssetImage(
                  listOfIcon(catMain.imgId.toString()),
                ),
              ),
            );
          },
          childCount: categories.length,
        ),
      ),
    );
  }
}

/// The categories as lines. A swipe deletes one.
class CategoryList extends StatelessWidget {
  const CategoryList({
    Key? key,
    required this.controller,
    required this.categories,
    required this.firstKey,
    required this.horizontalPad,
    required this.onOpen,
    required this.onDelete,
  }) : super(key: key);

  final HomeScreenController controller;
  final List<CatMainModel> categories;
  final GlobalKey firstKey;
  final double horizontalPad;
  final ValueChanged<CatMainModel> onOpen;
  final ValueChanged<CatMainModel> onDelete;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: EdgeInsets.only(
          left: horizontalPad, right: horizontalPad, bottom: 24),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            CatMainModel catMain = categories[index];
            int count =
                controller.getTitleDataContain(catMain.catId.toString()).length;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SwipeActionCell(
                key: Key(catMain.catId.toString()),
                backgroundColor: Colors.transparent,
                trailingActions: [
                  SwipeAction(
                    backgroundRadius: 20.0,
                    performsFirstActionWithFullSwipe: false,
                    widthSpace: 88,
                    color: CodeLockColor.accentRose,
                    content: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.delete_outline_rounded,
                            color: Colors.white, size: 26),
                        const SizedBox(height: 4),
                        Text(
                          allLanguages!.delete,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    onTap: (handler) async {
                      handler(false);
                      onDelete(catMain);
                    },
                  ),
                ],
                child: GestureDetector(
                  key: index == 0 ? firstKey : null,
                  onTap: () => onOpen(catMain),
                  child: Home_container(
                    isLocked: _isLocked(catMain, count),
                    Label: catMain.catName.toString(),
                    CountNo: count,
                    imgId: catMain.imgId,
                    MenuIcon: AssetImage(
                      listOfIcon(catMain.imgId.toString()),
                    ),
                  ),
                ),
              ),
            );
          },
          childCount: categories.length,
        ),
      ),
    );
  }
}
