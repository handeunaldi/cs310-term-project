import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/crew.dart';
import '../models/place.dart';
import '../providers/crew_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/text_styles.dart';
import '../widgets/crew_code_sheet.dart';
import '../widgets/crew_list_tile.dart';
import '../widgets/place_card.dart';

class CrewsScreen extends StatefulWidget {
  final List<Place> spotsToShare;

  const CrewsScreen({super.key, this.spotsToShare = const []});

  @override
  State<CrewsScreen> createState() => _CrewsScreenState();
}

class _CrewsScreenState extends State<CrewsScreen> {
  bool _working = false;
  bool _shared = false;

  bool get _sharing => widget.spotsToShare.isNotEmpty && !_shared;

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _run(Future<void> Function() work, String onError) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await work();
    } catch (_) {
      _message(onError);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _newCrew() async {
    final provider = context.read<CrewProvider>();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _CrewNameDialog(store: provider),
    );
    if (name == null || !mounted) return;
    await _run(() async {
      final sharing = _sharing;
      final crew = await provider.create(
        name,
        sharing ? widget.spotsToShare : const [],
      );
      if (!mounted) return;
      if (sharing) setState(() => _shared = true);
      _message(sharing ? 'Crew created and picks shared.' : 'Crew created.');
      await _showCode(crew, isNew: true);
    }, 'Could not create your crew. Please try again.');
  }

  Future<void> _showCode(Crew crew, {bool isNew = false}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => CrewCodeSheet(crew: crew, isNew: isNew),
    );
  }

  Future<void> _joinCrew() async {
    final provider = context.read<CrewProvider>();
    final joined = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _JoinCrewDialog(store: provider),
    );
    if (joined == true) _message('You joined the crew.');
  }

  Future<void> _share(Crew crew) async {
    final provider = context.read<CrewProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Share picks with ${crew.name}?'),
        content: Text(
          '${widget.spotsToShare.length} selected places will be visible to crew members.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Share'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      await provider.share(crew, widget.spotsToShare);
      if (!mounted) return;
      setState(() => _shared = true);
      _message('Picks shared with ${crew.name}.');
    }, 'Could not share your picks. Please try again.');
  }

  Future<void> _rename(Crew crew) async {
    final provider = context.read<CrewProvider>();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _CrewNameDialog(store: provider, crew: crew),
    );
    if (name == null || name == crew.name || !mounted) return;
    await _run(() async {
      await provider.rename(crew, name);
      _message('Crew renamed.');
    }, 'Could not rename the crew. Please try again.');
  }

  Future<void> _delete(Crew crew) async {
    final provider = context.read<CrewProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${crew.name}?'),
        content: const Text(
          'This removes the crew and its shared picks for every member.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      await provider.delete(crew);
      _message('Crew deleted.');
    }, 'Could not delete the crew. Please try again.');
  }

  Future<void> _openCrew(Crew crew) async {
    final action = await Navigator.push<_CrewAction>(
      context,
      MaterialPageRoute(builder: (_) => _CrewDetailsScreen(crewId: crew.id)),
    );
    if (!mounted || action == null) return;
    final current = context
        .read<CrewProvider>()
        .crews
        .where((item) => item.id == crew.id)
        .firstOrNull;
    if (current == null) return;
    switch (action) {
      case _CrewAction.invite:
        await _showCode(current);
      case _CrewAction.rename:
        await _rename(current);
      case _CrewAction.delete:
        await _delete(current);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CrewProvider>();
    final canWrite = !_working && !provider.isLoading && !provider.loadFailed;
    return Scaffold(
      appBar: AppBar(title: Text(_sharing ? 'Share with a crew' : 'Crews')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.large),
          children: [
            if (_sharing) ...[
              Text(
                'Choose a crew for ${widget.spotsToShare.length} selected places.',
              ),
              const SizedBox(height: AppSpacing.small),
            ],
            OutlinedButton.icon(
              onPressed: canWrite ? _newCrew : null,
              icon: const Icon(Icons.add_circle_outline),
              label: Text(_sharing ? 'Create crew and share' : 'Create crew'),
            ),
            const SizedBox(height: AppSpacing.small),
            OutlinedButton.icon(
              onPressed: canWrite ? _joinCrew : null,
              icon: const Icon(Icons.group_add_outlined),
              label: const Text('Join crew'),
            ),
            const SizedBox(height: AppSpacing.medium),
            if (provider.isLoading || _working) const LinearProgressIndicator(),
            if (provider.loadFailed)
              TextButton(
                onPressed: provider.reload,
                child: const Text('Could not load crews. Retry'),
              )
            else if (!provider.isLoading && provider.crews.isEmpty)
              const Text('No crews yet. Create or join a crew to get started.')
            else
              for (final (index, crew) in provider.crews.indexed) ...[
                CrewListTile(
                  crew: crew,
                  index: index,
                  trailingIcon: _sharing
                      ? Icons.share_outlined
                      : Icons.chevron_right,
                  onTap: canWrite
                      ? () => _sharing ? _share(crew) : _openCrew(crew)
                      : null,
                ),
                const SizedBox(height: AppSpacing.small),
              ],
          ],
        ),
      ),
    );
  }
}

enum _CrewAction { invite, rename, delete }

class _CrewDetailsScreen extends StatelessWidget {
  final String crewId;

  const _CrewDetailsScreen({required this.crewId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CrewProvider>();
    final crew = provider.crews.where((item) => item.id == crewId).firstOrNull;
    if (provider.loadFailed || provider.isLoading || crew == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Crew')),
        body: Center(
          child: provider.isLoading
              ? const CircularProgressIndicator()
              : provider.loadFailed
              ? TextButton(
                  onPressed: provider.reload,
                  child: const Text('Could not load crew. Retry'),
                )
              : const Text('This crew is unavailable.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(crew.name)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.large),
        children: [
          Text(crew.summary, style: AppTextStyles.label),
          const SizedBox(height: AppSpacing.medium),
          if (crew.inviteCode.isNotEmpty)
            OutlinedButton(
              onPressed: () => Navigator.pop(context, _CrewAction.invite),
              child: const Text('Invite code'),
            ),
          if (crew.ownerId == provider.userId) ...[
            OutlinedButton(
              onPressed: () => Navigator.pop(context, _CrewAction.rename),
              child: const Text('Rename crew'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, _CrewAction.delete),
              child: const Text('Delete crew'),
            ),
          ],
          const SizedBox(height: AppSpacing.medium),
          const Text('Shared picks', style: AppTextStyles.label),
          if (crew.spotIds.isEmpty) const Text('No places shared yet.'),
          for (final id in crew.spotIds)
            if (crew.sharedPlaces[id] case final place?)
              PlaceCard(place: place)
            else
              ListTile(title: Text(id)),
        ],
      ),
    );
  }
}

class _JoinCrewDialog extends StatefulWidget {
  final CrewProvider store;

  const _JoinCrewDialog({required this.store});

  @override
  State<_JoinCrewDialog> createState() => _JoinCrewDialogState();
}

class _JoinCrewDialogState extends State<_JoinCrewDialog> {
  String _code = '';
  String? _error;
  bool _joining = false;

  Future<void> _submit() async {
    if (_joining) return;
    if (_code.length != 5) {
      setState(() => _error = 'Enter the five-digit crew code.');
      return;
    }

    setState(() {
      _joining = true;
      _error = null;
    });
    String? error;
    try {
      final result = await widget.store.join(_code);
      error = switch (result) {
        JoinCrewResult.joined => null,
        JoinCrewResult.alreadyMember => 'You are already in this crew.',
        JoinCrewResult.codeNotFound => 'No crew found for this code.',
      };
      if (error == null) {
        if (mounted) Navigator.pop(context, true);
        return;
      }
    } catch (_) {
      error = 'Could not join the crew. Please try again.';
    }
    if (mounted) {
      setState(() {
        _joining = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_joining,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Join a crew'),
        content: TextField(
          autofocus: true,
          enabled: !_joining,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          decoration: InputDecoration(
            labelText: 'Crew code',
            errorText: _error,
            border: const OutlineInputBorder(),
          ),
          onChanged: (code) {
            _code = code;
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _submit(),
        ),
        actions: [
          TextButton(
            onPressed: _joining ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _joining ? null : _submit,
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }
}

class _CrewNameDialog extends StatefulWidget {
  final CrewProvider store;

  final Crew? crew;

  const _CrewNameDialog({required this.store, this.crew});

  @override
  State<_CrewNameDialog> createState() => _CrewNameDialogState();
}

class _CrewNameDialogState extends State<_CrewNameDialog> {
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
