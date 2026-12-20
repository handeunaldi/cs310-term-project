import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/crew.dart';
import '../models/place.dart';
import '../providers/auth_provider.dart';
import '../providers/crew_provider.dart';
import '../theme/app_spacing.dart';
import '../widgets/crew_code_sheet.dart';
import '../widgets/crew_list_tile.dart';
import '../widgets/crew_name_dialog.dart';
import 'crew_details_screen.dart';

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
      builder: (_) => CrewNameDialog(store: provider),
    );
    if (name == null || !mounted) return;
    await _run(() async {
      final sharing = _sharing;
      final crew = await provider.create(
        name,
        sharing ? widget.spotsToShare : const [],
        context.read<AuthProvider>().user?.displayName,
      );
      if (!mounted) return;
      if (sharing) setState(() => _shared = true);
      _message(sharing ? 'Crew created and places added.' : 'Crew created.');
      await CrewCodeSheet.show(context, crew, isNew: true);
    }, 'Could not create your crew. Please try again.');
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
        title: Text('Add places to ${crew.name}?'),
        content: const Text(
          'Crew members can vote for these places in the crew round.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Add places'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      await provider.share(
        crew,
        widget.spotsToShare,
        context.read<AuthProvider>().user?.displayName,
      );
      if (!mounted) return;
      setState(() => _shared = true);
      _message('Places added to ${crew.name}.');
    }, 'Could not add places. Please try again.');
  }

  void _openCrew(Crew crew) => Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => CrewDetailsScreen(crewId: crew.id)),
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CrewProvider>();
    final canWrite = !_working && !provider.isLoading && !provider.loadFailed;
    return Scaffold(
      appBar: AppBar(title: Text(_sharing ? 'Add places to a crew' : 'Crews')),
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
            FilledButton.icon(
              onPressed: canWrite ? _newCrew : null,
              icon: const Icon(Icons.add_circle_outline),
              label: Text(
                _sharing ? 'Create crew and add places' : 'Create crew',
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            FilledButton.icon(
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
