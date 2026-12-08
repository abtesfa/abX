
import 'package:flutter/material.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/abx_app_bar.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../data/vault_local_data_source.dart';

class VaultsScreen extends StatefulWidget {
  const VaultsScreen({super.key});

  @override
  State<VaultsScreen> createState() => _VaultsScreenState();
}

class _VaultsScreenState extends State<VaultsScreen> {
  final VaultLocalDataSource _source = VaultLocalDataSource();

  late Future<List<Map<String, Object?>>> _vaults;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _vaults = _initializeAndLoad();
  }

  Future<List<Map<String, Object?>>> _initializeAndLoad() async {
    await _source.ensurePersonalVault();
    return _source.getVaults();
  }

  Future<void> _createSharedVault() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create shared vault'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Vault name',
                  hintText: 'e.g. Family Vault',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameController.text.trim();

              if (name.isEmpty) return;

              Navigator.pop(context, {
                'name': name,
                'description': descriptionController.text.trim(),
              });
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    nameController.dispose();
    descriptionController.dispose();

    if (result == null) return;

    await _source.createVault(
      name: result['name']!,
      description: result['description'],
    );

    if (mounted) setState(_load);
  }

  Future<void> _manageMembers(
    Map<String, Object?> vault,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VaultMembersScreen(
          vaultId: vault['id'] as String,
          vaultName: vault['name'] as String,
        ),
      ),
    );

    if (mounted) setState(_load);
  }

  Future<void> _deleteVault(String id) async {
    await _source.deleteVault(id);

    if (mounted) setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('abX Vaults'),
        actions: const [AbxAppBarActions()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createSharedVault,
        icon: const Icon(Icons.add),
        label: const Text('New shared vault'),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _vaults,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load vaults: ${snapshot.error}'),
            );
          }

          final vaults = snapshot.data ?? [];

          if (vaults.isEmpty) {
            return const EmptyState(
              title: 'No vaults found',
              subtitle: 'Create your first vault.',
              icon: Icons.shield_outlined,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: vaults.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final vault = vaults[index];
              final personal =
                  (vault['is_personal'] as int? ?? 0) == 1;

              return VaultCard(
                child: ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.paleCoral,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      personal
                          ? Icons.lock_outline
                          : Icons.people_outline,
                      color: AppColors.coral,
                    ),
                  ),
                  title: Text(
                    '${vault['name']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    personal
                        ? 'Personal vault • Private'
                        : 'Shared vault • Local setup',
                  ),
                  trailing: personal
                      ? const Icon(
                          Icons.lock,
                          color: AppColors.success,
                        )
                      : PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'members') {
                              _manageMembers(vault);
                            } else if (value == 'delete') {
                              _deleteVault(vault['id'] as String);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'members',
                              child: Text('Manage members'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete vault'),
                            ),
                          ],
                        ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class VaultMembersScreen extends StatefulWidget {
  const VaultMembersScreen({
    super.key,
    required this.vaultId,
    required this.vaultName,
  });

  final String vaultId;
  final String vaultName;

  @override
  State<VaultMembersScreen> createState() =>
      _VaultMembersScreenState();
}

class _VaultMembersScreenState extends State<VaultMembersScreen> {
  final VaultLocalDataSource _source = VaultLocalDataSource();

  late Future<List<Map<String, Object?>>> _members;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _members = _source.getMembers(widget.vaultId);
  }

  Future<void> _addMember() async {
    final userController = TextEditingController();
    String role = 'viewer';

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add vault member'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: userController,
                decoration: const InputDecoration(
                  labelText: 'Account user ID',
                  hintText: 'Enter the registered account ID',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(
                  labelText: 'Role',
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'viewer',
                    child: Text('Viewer'),
                  ),
                  DropdownMenuItem(
                    value: 'editor',
                    child: Text('Editor'),
                  ),
                  DropdownMenuItem(
                    value: 'admin',
                    child: Text('Admin'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => role = value);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final userId = userController.text.trim();
                if (userId.isEmpty) return;

                Navigator.pop(context, {
                  'userId': userId,
                  'role': role,
                });
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    userController.dispose();

    if (result == null) return;

    await _source.addMember(
      vaultId: widget.vaultId,
      userId: result['userId']!,
      role: result['role']!,
    );

    if (mounted) setState(_load);
  }

  Future<void> _changeRole(
    String memberId,
    String role,
  ) async {
    await _source.updateMemberRole(
      memberId: memberId,
      role: role,
    );

    if (mounted) setState(_load);
  }

  Future<void> _remove(String memberId) async {
    await _source.removeMember(memberId);

    if (mounted) setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.vaultName} members'),
        actions: const [AbxAppBarActions()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addMember,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add member'),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _members,
        builder: (context, snapshot) {
          final members = snapshot.data ?? [];

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (members.isEmpty) {
            return const EmptyState(
              title: 'No members yet',
              subtitle: 'Add a registered account to this vault.',
              icon: Icons.people_outline,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: members.length,
            itemBuilder: (context, index) {
              final member = members[index];

              return VaultCard(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.paleCoral,
                    child: Icon(
                      Icons.person_outline,
                      color: AppColors.coral,
                    ),
                  ),
                  title: Text('User ${member['user_id']}'),
                  subtitle: Text(
                    '${member['role']} • ${member['status']}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'remove') {
                        _remove(member['id'] as String);
                      } else {
                        _changeRole(
                          member['id'] as String,
                          value,
                        );
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'viewer',
                        child: Text('Set Viewer'),
                      ),
                      PopupMenuItem(
                        value: 'editor',
                        child: Text('Set Editor'),
                      ),
                      PopupMenuItem(
                        value: 'admin',
                        child: Text('Set Admin'),
                      ),
                      PopupMenuItem(
                        value: 'remove',
                        child: Text('Remove member'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
