import 'package:flutter/material.dart';

import '../models/crew.dart';
import '../providers/crew_provider.dart';
import '../theme/text_styles.dart';

class CrewNameDialog extends StatefulWidget {
  final CrewProvider store;

  final Crew? crew;

  const CrewNameDialog({super.key, required this.store, this.crew});

  @override
  State<CrewNameDialog> createState() => _CrewNameDialogState();
}

class _CrewNameDialogState extends State<CrewNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.crew?.name);

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, _nameController.text.trim());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.crew == null ? 'Name your crew' : 'Rename crew'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nameController,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          style: AppTextStyles.body,
          decoration: const InputDecoration(
            labelText: 'Crew name',
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            final name = value?.trim() ?? '';
            if (name.isEmpty) {
              return 'Enter a crew name.';
            }
            if (widget.store.hasName(name, excluding: widget.crew?.id)) {
              return 'You already have a crew with this name.';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.crew == null ? 'Get code' : 'Save'),
        ),
      ],
    );
  }
}
