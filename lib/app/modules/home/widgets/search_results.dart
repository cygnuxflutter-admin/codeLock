import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/code_lock_container.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';

/// The records that match the search, as a sliver.
class SearchResults extends StatelessWidget {
  const SearchResults({
    Key? key,
    required this.controller,
    required this.matchedRecords,
    required this.horizontalPad,
    required this.onOpen,
  }) : super(key: key);

  final HomeScreenController controller;
  final List<TitleModel> matchedRecords;
  final double horizontalPad;
  final ValueChanged<TitleModel> onOpen;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final rec = matchedRecords[index];
            final catName = controller.categoryNameFor(rec.catId);
            final catImgId = controller.categoryImgIdFor(rec.catId);
            final recSpec = CategoryVisualSpec.resolve(
              catName,
              imgId: catImgId,
            );
            final recPalette = recSpec.palette(CodeLockColor.isDark);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                key: Key('search_record_${rec.titleId}'),
                onTap: () => onOpen(rec),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: recPalette.surfaceGradient,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: recPalette.borderColor,
                      width: 1.15,
                    ),
                  ),
                  child: Row(
                    children: [
                      CategoryBadgeIcon(
                        spec: recSpec,
                        palette: recPalette,
                        iconSize: 18,
                        padding: 8,
                        radius: 11,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rec.titleName ?? 'Record',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: recPalette.titleColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              catName,
                              style: TextStyle(
                                color: recPalette.subtitleColor,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                        color: recPalette.chevronColor,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          childCount: matchedRecords.length > 8 ? 8 : matchedRecords.length,
        ),
      ),
    );
  }
}
