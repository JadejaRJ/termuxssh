import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/ssh_connection.dart';
import '../providers/connection_provider.dart';

class AddEditScreen extends StatefulWidget {
  final SshConnection? connection;

  const AddEditScreen({super.key, this.connection});

  bool get isEditing => connection != null;

  @override
  State<AddEditScreen> createState() => _AddEditScreenState();
}

class _AddEditScreenState extends State<AddEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _hostCtrl;
  late final TextEditingController _portCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _passCtrl;
  bool _showPassword = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.connection;
    _nameCtrl = TextEditingController(text: c?.name ?? '');
    _hostCtrl = TextEditingController(text: c?.host ?? '');
    _portCtrl = TextEditingController(text: (c?.port ?? 22).toString());
    _userCtrl = TextEditingController(text: c?.username ?? '');
    _passCtrl = TextEditingController();
    if (c?.id != null) _loadPassword(c!.id!);
  }

  Future<void> _loadPassword(int id) async {
    final pw = await context.read<ConnectionProvider>().getPassword(id);
    if (mounted) _passCtrl.text = pw;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final conn = SshConnection(
      id: widget.connection?.id,
      name: _nameCtrl.text.trim(),
      host: _hostCtrl.text.trim(),
      port: int.parse(_portCtrl.text.trim()),
      username: _userCtrl.text.trim(),
    );

    try {
      final provider = context.read<ConnectionProvider>();
      if (widget.isEditing) {
        await provider.update(conn, _passCtrl.text);
      } else {
        await provider.add(conn, _passCtrl.text);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: const Text('Delete Connection',
            style: TextStyle(color: Colors.white)),
        content: Text('Delete "${widget.connection!.name}"?',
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
    if (confirmed == true && mounted) {
      await context.read<ConnectionProvider>().delete(widget.connection!);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.isEditing ? 'Edit Connection' : 'New Connection'),
        actions: [
          if (widget.isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: 'Delete',
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(
                ctrl: _nameCtrl,
                label: 'Connection Name',
                hint: 'e.g. Home Server',
                icon: Icons.label_outline,
                validator: (v) =>
                    v?.trim().isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              _field(
                ctrl: _hostCtrl,
                label: 'Host / IP Address',
                hint: 'e.g. 192.168.1.100',
                icon: Icons.dns_outlined,
                type: TextInputType.url,
                validator: (v) =>
                    v?.trim().isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              _field(
                ctrl: _portCtrl,
                label: 'Port',
                hint: '22',
                icon: Icons.settings_ethernet,
                type: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null || n < 1 || n > 65535) {
                    return 'Enter a valid port (1–65535)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _field(
                ctrl: _userCtrl,
                label: 'Username',
                hint: 'e.g. root',
                icon: Icons.person_outline,
                validator: (v) =>
                    v?.trim().isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passCtrl,
                obscureText: !_showPassword,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'SSH password (optional)',
                  prefixIcon: Icon(Icons.lock_outline, color: color),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: Colors.grey,
                    ),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Password is encrypted on device. Leave blank to be prompted each time.',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _saving ? 'Saving…' : 'Save Connection',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController ctrl,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? type,
    String? Function(String?)? validator,
  }) {
    final color = Theme.of(context).colorScheme.primary;
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: color),
      ),
      validator: validator,
    );
  }
}
