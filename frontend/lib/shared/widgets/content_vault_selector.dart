import 'package:flutter/material.dart';

import '../../features/vaults/data/vault_local_data_source.dart';
import '../theme/app_colors.dart';
import 'shared_widgets.dart';

/// Assigns an item to a personal or shared vault on the local device.
/// Remote collaboration is not implied; synchronization requires the backend.
class ContentVaultSelector extends StatefulWidget {
  const ContentVaultSelector({
    super.key,
    required this.itemId,
    required this.itemType,
    required this.currentVaultId,
    this.onChanged,
  });

  final String itemId;
  final String itemType;
  final String? currentVaultId;
  final VoidCallback? onChanged;

  @override
  State<ContentVaultSelector> createState() =>
      _ContentVaultSelectorState();
}

class _ContentVaultSelectorState extends State<ContentVaultSelector> {
  static const _unassigned = '__unassigned__';
  final VaultLocalDataSource _source = VaultLocalDataSource();
  late Future<List<Map<String, Object?>>> _vaultsFuture;
  String? _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentVaultId ?? _unassigned;
    _vaultsFuture = _loadVaults();
  }

  Future<List<Map<String, Object?>>> _loadVaults() async {
    await _source.ensurePersonalVault();
    return _source.getVaults();
  }

  @override
  void didUpdateWidget(covariant ContentVaultSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentVaultId != widget.currentVaultId) {
      _selected = widget.currentVaultId ?? _unassigned;
    }
  }

  Future<void> _assign(String? value) async {
    if (value == null || _saving) return;
    setState(() {
      _selected = value;
      _saving = true;
    });

    try {
      await _source.assignContentToVault(
        itemId: widget.itemId,
        itemType: widget.itemType,
        vaultId: value == _unassigned ? null : value,
      );
      widget.onChanged?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vault assignment saved locally.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _selected = widget.currentVaultId ?? _unassigned;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not assign this item: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return VaultCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: FutureBuilder<List<Map<String, Object?>>>(
          future: _vaultsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return Text('Could not load vaults: ${snapshot.error}');
            }

            final vaults = snapshot.data ?? const [];
            final availableIds = vaults
                .map((vault) => vault['id'] as String)
                .toSet();
            final selected = availableIds.contains(_selected)
                ? _selected!
                : _unassigned;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield_outlined, color: AppColors.coral),
                    const SizedBox(width: 8),
                    const Text(
                      'Stored in vault',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selected,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Choose a vault',
                    prefixIcon: Icon(Icons.folder_outlined),
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: _unassigned,
                      child: Text('Not assigned to a vault'),
                    ),
                    ...vaults.map((vault) {
                      final isPersonal =
                          (vault['is_personal'] as int? ?? 0) == 1;
                      return DropdownMenuItem<String>(
                        value: vault['id'] as String,
                        child: Text(
                          '${vault['name']} · ${isPersonal ? 'Personal' : 'Shared'}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }),
                  ],
                  onChanged: _saving ? null : _assign,
                ),
                if (_saving) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
