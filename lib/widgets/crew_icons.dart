import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/crew_icon_provider.dart';
import '../theme/app_spacing.dart';

final Map<String, IconData> crewIcons = {
  'Coffee': Icons.local_cafe,
  'Food': Icons.restaurant,
  'Pizza': Icons.local_pizza,
  'Dessert': Icons.cake,
  'Bar': Icons.local_bar,
  'Music': Icons.music_note,
  'Park': Icons.park,
  'Beach': Icons.beach_access,
  'School': Icons.school,
  'Football': Icons.sports_soccer,
  'Travel': Icons.flight,
  'Heart': Icons.favorite,
};

class CrewIconPicker extends StatelessWidget {
  final String crewId;

  const CrewIconPicker({super.key, required this.crewId});

  Future<void> _choose(BuildContext context, String name) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<CrewIconProvider>().choose(crewId, name);
    } catch (error) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save the icon. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = context.watch<CrewIconProvider>().iconFor(crewId);
    return Wrap(
      spacing: AppSpacing.small,
      runSpacing: AppSpacing.small,
      children: [
        for (var name in crewIcons.keys)
          CircleAvatar(
            radius: 24,
            backgroundColor: name == selected ? colors.primary : colors.surface,
            child: IconButton(
              tooltip: name,
              icon: Icon(
                crewIcons[name],
                color: name == selected ? colors.onPrimary : colors.onSurface,
              ),
              onPressed: () => _choose(context, name),
            ),
          ),
      ],
    );
  }
}
