import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Local-only sample content shown until the user adds real items.
class AbxMockPreview extends StatelessWidget {
  const AbxMockPreview({super.key, required this.title, required this.subtitle, required this.items, this.grid = false});
  final String title;
  final String subtitle;
  final List<AbxMockItem> items;
  final bool grid;

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), children: [
      Row(children: [Expanded(child: Text(title, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.ink))), Chip(label: const Text('Sample preview', style: TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact, backgroundColor: AppColors.surfaceAlt)]),
      const SizedBox(height: 4), Text(subtitle, style: TextStyle(color: AppColors.secondary, fontSize: 12)),
      const SizedBox(height: 14),
      if (grid) Wrap(spacing: 10, runSpacing: 10, children: items.map((item) => SizedBox(width: (MediaQuery.sizeOf(context).width - 42) / 2, child: _MockCard(item: item))).toList())
      else ...items.map((item) => Padding(padding: const EdgeInsets.only(bottom: 9), child: _MockCard(item: item))),
      const SizedBox(height: 10), Text('These examples are display-only. Your real items will appear here after you add or import them.', style: TextStyle(color: AppColors.muted, fontSize: 11)),
    ]);
  }
}

class AbxMockItem {
  AbxMockItem(this.title, this.detail, this.icon, {this.color, this.tag});
  final String title; final String detail; final IconData icon; final Color? color; final String? tag;
  Color get displayColor => color ?? AppColors.coralBorder;
}

class _MockCard extends StatelessWidget {
  const _MockCard({required this.item});
  final AbxMockItem item;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppColors.border), boxShadow: const [BoxShadow(color: Color(0x080E3340), blurRadius: 10, offset: Offset(0, 3))]), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 38, height: 38, decoration: BoxDecoration(color: item.displayColor.withValues(alpha: .12), borderRadius: BorderRadius.circular(11)), child: Icon(item.icon, color: item.displayColor, size: 21)), const SizedBox(width: 11), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)), const SizedBox(height: 3), Text(item.detail, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: AppColors.secondary)), if (item.tag != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(item.tag!, style: TextStyle(fontSize: 10, color: item.displayColor, fontWeight: FontWeight.w700))) ]))]));
}
