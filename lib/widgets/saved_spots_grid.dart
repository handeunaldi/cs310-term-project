import 'package:flutter/material.dart';

import '../models/place.dart';
import '../theme/text_styles.dart';
import 'place_photo.dart';

// Photo grid for the saved places on Profile.
// Copied from the layout Tuna Genç wrote in explore_screen.dart. We only
// changed how the last group is placed.
class SavedSpotsGrid extends StatelessWidget {
  final int itemCount;
  final Widget Function(int index) itemBuilder;

  const SavedSpotsGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 6.0;
        final tileWidth = (constraints.maxWidth - gap * 2) / 3;

        // The last group keeps the same order and leaves missing places empty
        Widget tile(int index) =>
            index < itemCount ? itemBuilder(index) : const SizedBox();

        Widget stack(int top, int bottom) {
          return Expanded(
            child: Column(
              children: [
                Expanded(child: tile(top)),
                const SizedBox(height: gap),
                Expanded(child: tile(bottom)),
              ],
            ),
          );
        }

        return Column(
          children: [
            for (var start = 0; start < itemCount; start += 5) ...[
              if (start > 0) const SizedBox(height: gap),
              if (start + 3 <= itemCount)
                SizedBox(
                  height: tileWidth * 2 + gap,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (start.isEven) ...[
                        Expanded(child: tile(start)),
                        const SizedBox(width: gap),
                        stack(start + 1, start + 3),
                        const SizedBox(width: gap),
                        stack(start + 2, start + 4),
                      ] else ...[
                        stack(start + 1, start + 3),
                        const SizedBox(width: gap),
                        stack(start + 2, start + 4),
                        const SizedBox(width: gap),
                        Expanded(child: tile(start)),
                      ],
                    ],
                  ),
                )
              else
                Align(
                  alignment: Alignment.topLeft,
                  child: Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (var index = start; index < itemCount; index++)
                        SizedBox.square(
                          dimension: tileWidth,
                          child: tile(index),
                        ),
                    ],
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

// Photo tile with the place name, also copied from Tuna's Explore code.
// We left out the label that shows who saved the place.
class SavedSpotTile extends StatelessWidget {
  final Place place;
  final VoidCallback onTap;

  const SavedSpotTile({super.key, required this.place, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: place.name,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PlacePhoto(place: place),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xDB191815)],
                  stops: [0.22, 1],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label.copyWith(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(onTap: onTap),
            ),
          ],
        ),
      ),
    );
  }
}
