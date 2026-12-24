import 'package:cached_network_image/cached_network_image.dart';
import 'package:fit_book/image_capture.dart';
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/database/database.dart';
import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/utils.dart';
import 'package:material_ui/material_ui.dart';

class FoodItemRow extends StatelessWidget {
  const FoodItemRow({
    super.key,
    required this.food,
    required this.isSelected,
    required this.showImages,
    required this.onTap,
    required this.onLongPress,
  });

  final FoodsCompanion food;
  final bool isSelected;
  final bool showImages;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    Widget? image;
    if (showImages && food.imageFile.value?.isNotEmpty == true)
      image = storedImage(
        food.imageFile.value!,
        cacheWidth: ((usesDesktopInteractions(context) ? 40 : 50) *
                MediaQuery.devicePixelRatioOf(context))
            .round(),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _placeholder(colorScheme),
      );
    else if (showImages && food.smallImage.value?.isNotEmpty == true)
      image = CachedNetworkImage(
        imageUrl: food.smallImage.value!,
        memCacheWidth: ((usesDesktopInteractions(context) ? 40 : 50) *
                MediaQuery.devicePixelRatioOf(context))
            .round(),
        fit: BoxFit.cover,
        placeholder: (_, __) => _placeholder(colorScheme),
        errorWidget: (_, __, ___) => _placeholder(colorScheme),
      );

    final desktop = usesDesktopInteractions(context);
    final imageSize = desktop ? 40.0 : 50.0;
    return ListTile(
      dense: desktop,
      visualDensity: desktop ? VisualDensity.compact : null,
      minVerticalPadding: desktop ? 0 : null,
      contentPadding:
          desktop ? const EdgeInsets.symmetric(horizontal: 12) : null,
      tileColor: isSelected
          ? Theme.of(context).colorScheme.primary.withValues(alpha: .08)
          : null,
      leading: Container(
        width: imageSize,
        height: imageSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: colorScheme.surfaceContainerHighest,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: image ?? _placeholder(colorScheme),
        ),
      ),
      title: Text(food.name.value),
      subtitle: () {
        return Row(
          children: [
            Text(
              context.l10n.kcalValue(
                formatDisplayNumber(
                  context,
                  food.calories.value ?? 0,
                  maximumFractionDigits: 0,
                ),
              ),
            ),
            if (food.favorite.value == true) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.favorite,
                size: 12,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ],
        );
      }(),
      trailing: usesDesktopInteractions(context)
          ? Checkbox(value: isSelected, onChanged: (_) => onLongPress())
          : null,
      onTap: onTap,
      onLongPress: usesDesktopInteractions(context) ? null : onLongPress,
    );
  }

  Widget _placeholder(ColorScheme colorScheme) => Container(
        color: colorScheme.surfaceContainerHighest,
        child: Icon(Icons.restaurant, color: colorScheme.onSurfaceVariant),
      );
}
