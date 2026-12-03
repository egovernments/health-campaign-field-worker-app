// Developer dialog: messages from a server, or pasted JSON.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flow_preview/src/flows/config_loader.dart';
import 'package:flow_preview/src/core/localization.dart';
import 'package:flow_preview/src/messages/messages_loader.dart';

/// Dialog with two ways to get messages: from a server, or pasted JSON.
Future<List<PreviewMessage>?> showMessagesDialog(
  BuildContext context, {
  PreviewModule? module,
}) {
  return showDialog<List<PreviewMessage>>(
    context: context,
    builder: (_) => _MessagesDialog(module: module),
  );
}

class _MessagesDialog extends StatefulWidget {
  final PreviewModule? module;

  const _MessagesDialog({this.module});

  @override
  State<_MessagesDialog> createState() => _MessagesDialogState();
}

class _MessagesDialogState extends State<_MessagesDialog> {
  static final _d = MessageServerSettings.pageDefaults;
  final _host = TextEditingController(text: _d.host);
  final _tenant = TextEditingController(text: _d.tenant);
  final _locale = TextEditingController(text: _d.locale);
  final _hierarchy = TextEditingController(text: _d.hierarchy);
  late final _modules = TextEditingController(
      text: guessModules(widget.module, hierarchyType: _d.hierarchy));

  @override
  void initState() {
    super.initState();
    _restore();
  }

  /// Last values used in this browser (kept in localStorage).
  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _host.text = prefs.getString('preview.server') ?? _host.text;
      _tenant.text = prefs.getString('preview.tenant') ?? _tenant.text;
      _locale.text = prefs.getString('preview.locale') ?? _locale.text;
      _hierarchy.text = prefs.getString('preview.hierarchy') ?? _hierarchy.text;
      _modules.text =
          guessModules(widget.module, hierarchyType: _hierarchy.text);
    } catch (_) {
      // Storage unavailable (private window): keep the defaults.
    }
  }

  Future<void> _remember() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('preview.server', _host.text.trim());
      await prefs.setString('preview.tenant', _tenant.text.trim());
      await prefs.setString('preview.locale', _locale.text.trim());
      await prefs.setString('preview.hierarchy', _hierarchy.text.trim());
    } catch (_) {}
  }

  final _pasted = TextEditingController();
  String? _error;
  bool _busy = false;

  Future<void> _fromServer() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final messages = await fetchMessages(
        host: _host.text.trim(),
        tenantId: _tenant.text.trim(),
        locale: _locale.text.trim(),
        modules: _modules.text.replaceAll(' ', ''),
      );
      if (messages.isNotEmpty) {
        if (lastMessagesLocale != null) _locale.text = lastMessagesLocale!;
        await _remember();
      }
      if (!mounted) return;
      if (messages.isEmpty) {
        setState(() => _error =
            'The server returned no messages for these modules. Check the '
                'tenant, locale and module names.');
        return;
      }
      Navigator.pop(context, messages);
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fromPaste() {
    try {
      Navigator.pop(context, parseMessages(_pasted.text));
    } catch (e) {
      setState(() => _error = 'Could not read the pasted messages: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: AlertDialog(
        title: const Text('Localisation messages'),
        content: SizedBox(
          width: 600,
          height: 380,
          child: Column(
            children: [
              const TabBar(
                  tabs: [Tab(text: 'From server'), Tab(text: 'Paste')]),
              const SizedBox(height: 12),
              Expanded(
                child: TabBarView(
                  children: [
                    ListView(
                      children: [
                        TextField(
                            controller: _host,
                            decoration:
                                const InputDecoration(labelText: 'Server')),
                        Row(children: [
                          Expanded(
                              child: TextField(
                                  controller: _tenant,
                                  decoration: const InputDecoration(
                                      labelText: 'Tenant'))),
                          const SizedBox(width: 12),
                          Expanded(
                              child: TextField(
                                  controller: _locale,
                                  decoration: const InputDecoration(
                                      labelText: 'Locale'))),
                        ]),
                        TextField(
                          controller: _hierarchy,
                          decoration: const InputDecoration(
                              labelText: 'Boundary hierarchy type',
                              helperText:
                                  'Adds hcm-boundary-<type>, as the app does.'),
                          onChanged: (v) => _modules.text =
                              guessModules(widget.module, hierarchyType: v),
                        ),
                        TextField(
                          controller: _modules,
                          decoration: const InputDecoration(
                            labelText: 'Modules (comma-separated)',
                            helperText: 'Same modules the app loads for this '
                                'flow; edit if needed.',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FilledButton(
                            onPressed: _busy ? null : _fromServer,
                            child:
                                Text(_busy ? 'Loading…' : 'Load from server'),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _pasted,
                            maxLines: null,
                            expands: true,
                            style: const TextStyle(
                                fontFamily: 'monospace', fontSize: 12),
                            decoration: const InputDecoration(
                              hintText:
                                  'Paste the localisation search response, or '
                                  '[{"code": "...", "message": "...", "locale": "en_IN"}]',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FilledButton(
                              onPressed: _fromPaste,
                              child: const Text('Load pasted messages')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }
}
