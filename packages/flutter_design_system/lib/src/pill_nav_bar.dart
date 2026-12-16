import 'package:flutter/material.dart';

import 'theme.dart';
import 'tokens.g.dart';

typedef JobyNavItem = ({IconData icon, String label});

/// The floating navigation pill of the mobile root screens, for narrow layouts.
class JobyPillNavBar extends StatelessWidget {
  const JobyPillNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelected,
  });

  final List<JobyNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final bar = Material(
      color: JobyColors.primary,
      borderRadius: BorderRadius.circular(JobyRadius.nav),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: JobySize.navHeight,
        child: Row(
          children: [
            for (final (index, item) in items.indexed)
              Expanded(child: _item(index, item)),
          ],
        ),
      ),
    );

    return SafeArea(
      top: false,
      // heightFactor keeps the bar from taking the whole bottom-bar slot.
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          // 480 for the pill plus its side margins.
          constraints: const BoxConstraints(maxWidth: 536),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, JobySpace.xl),
            child: bar,
          ),
        ),
      ),
    );
  }

  Widget _item(int index, JobyNavItem item) {
    final selected = index == currentIndex;

    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: () => onSelected(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? JobyColors.navIndicator : Colors.transparent,
              ),
              child: Icon(
                item.icon,
                size: JobySize.navIcon,
                color: JobyColors.onPrimary,
              ),
            ),
            Text(
              item.label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: JobyFonts.display,
                color: JobyColors.onPrimary,
                fontSize: selected ? JobyFontSize.nav : 10,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
