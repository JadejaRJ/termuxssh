import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/connection_provider.dart';
import '../models/ssh_connection.dart';
import '../services/termux_service.dart';
import '../widgets/connection_card.dart';
import 'add_edit_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _connect(BuildContext context, SshConnection conn) async {
    final provider = context.read<ConnectionProvider>();
    final password = await provider.getPassword(conn.id!);

    if (!context.mounted) return;

    final result = await TermuxService.launchSsh(
      host: conn.host,
      port: conn.port,
      username: conn.username,
      password: password,
    );

    if (!context.mounted) return;
    _showResult(context, result, conn.name);
  }

  void _showResult(BuildContext context, TermuxResult result, String name) {
    if (!result.success) {
      final msg = result.type == TermuxResultType.notInstalled
          ? 'Termux is not installed'
          : result.errorMessage ?? 'Failed to launch Termux';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red[800],
      ));
      return;
    }

    final msg = result.passwordInClipboard
        ? 'Connecting to $name — password copied to clipboard, paste when prompted'
        : 'Connecting to $name via sshpass…';

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: const Color(0xFF0F3460),
      duration: const Duration(seconds: 4),
    ));
  }

  void _goToAdd(BuildContext context) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => const AddEditScreen()));
  }

  void _goToEdit(BuildContext context, SshConnection conn) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => AddEditScreen(connection: conn)));
  }

  Future<void> _delete(BuildContext context, SshConnection conn) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: const Text('Delete Connection',
            style: TextStyle(color: Colors.white)),
        content: Text('Delete "${conn.name}"?',
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child:
                  const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<ConnectionProvider>().delete(conn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Icon(Icons.terminal, color: color),
          const SizedBox(width: 8),
          const Text('TermuxSSH',
              style:
                  TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5)),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'Setup guide',
            onPressed: () => _showSetupGuide(context),
          ),
        ],
      ),
      body: Consumer<ConnectionProvider>(
        builder: (context, provider, _) {
          if (provider.loading) {
            return Center(
                child: CircularProgressIndicator(color: color));
          }
          if (provider.connections.isEmpty) {
            return _buildEmpty(context);
          }
          return RefreshIndicator(
            onRefresh: provider.load,
            color: color,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: provider.connections.length,
              itemBuilder: (ctx, i) {
                final conn = provider.connections[i];
                return ConnectionCard(
                  connection: conn,
                  onConnect: () => _connect(ctx, conn),
                  onEdit: () => _goToEdit(ctx, conn),
                  onDelete: () => _delete(ctx, conn),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _goToAdd(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Connection'),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.terminal, size: 80, color: color.withOpacity(0.25)),
        const SizedBox(height: 16),
        Text('No Connections Yet',
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color.withOpacity(0.7))),
        const SizedBox(height: 8),
        Text('Tap + to save an SSH connection',
            style: TextStyle(color: Colors.grey[500])),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => _showSetupGuide(context),
          icon: const Icon(Icons.help_outline),
          label: const Text('Setup Guide'),
          style: OutlinedButton.styleFrom(foregroundColor: color),
        ),
      ]),
    );
  }

  void _showSetupGuide(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: const Text('Setup Guide',
            style: TextStyle(color: Color(0xFF00D2FF))),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _step('1', 'Enable external apps in Termux',
                  'echo "allow-external-apps = true" >> ~/.termux/termux.properties'),
              const SizedBox(height: 12),
              _step('2', 'Reload Termux configuration',
                  'Menu → Settings → Reload config\n(or restart Termux)'),
              const SizedBox(height: 12),
              _step('3', 'Install sshpass (for auto-password)',
                  'pkg install sshpass'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: const Text(
                  'Without sshpass the password is copied to clipboard automatically — long-press in Termux to paste when prompted.',
                  style: TextStyle(color: Colors.orange, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Got it')),
        ],
      ),
    );
  }

  Widget _step(String num, String title, String code) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        CircleAvatar(
          radius: 10,
          backgroundColor: const Color(0xFF00D2FF),
          child: Text(num,
              style: const TextStyle(
                  color: Colors.black,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 8),
        Expanded(
            child: Text(title,
                style:
                    const TextStyle(color: Colors.white70, fontSize: 13))),
      ]),
      const SizedBox(height: 4),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(code,
            style: const TextStyle(
                color: Color(0xFF00D2FF),
                fontSize: 11,
                fontFamily: 'monospace')),
      ),
    ]);
  }
}
