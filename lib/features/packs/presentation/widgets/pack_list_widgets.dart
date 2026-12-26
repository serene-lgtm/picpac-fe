part of '../pages/create_pack_page.dart';

class _PackEmptyState extends StatelessWidget {
  const _PackEmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ModuleEmptyState(message: message, semanticLabel: '空套组插画');
  }
}

class _PackList extends StatelessWidget {
  const _PackList({
    required this.packs,
    required this.itemsById,
    required this.onRefresh,
    required this.onPackTap,
  });

  final List<Pack> packs;
  final Map<String, Item> itemsById;
  final Future<void> Function() onRefresh;
  final ValueChanged<Pack> onPackTap;

  @override
  Widget build(BuildContext context) {
    return ListingListView(
      onRefresh: onRefresh,
      top: 19,
      spacing: 20,
      itemCount: (packs.length + 1) ~/ 2,
      itemBuilder: (context, row) {
        // Let the captions set the row height at larger text scales.
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            for (final index in [row * 2, row * 2 + 1])
              Expanded(
                child: index >= packs.length
                    ? const SizedBox.shrink()
                    : _PackGridCard(
                        pack: packs[index],
                        itemsById: itemsById,
                        onTap: () => onPackTap(packs[index]),
                      ),
              ),
          ],
        );
      },
    );
  }
}

class _PackGridCard extends StatelessWidget {
  const _PackGridCard({
    required this.pack,
    required this.itemsById,
    required this.onTap,
  });

  final Pack pack;
  final Map<String, Item> itemsById;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = pack.items.where(itemsById.containsKey).length;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => PackAvatar(
              items: pack.items.map((id) => itemsById[id]),
              coverSize: constraints.maxWidth,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
            child: Text(
              pack.name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ListingStyle.title.copyWith(
                color: const Color(0xFF0A3036),
                fontSize: 16,
                letterSpacing: .55,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '$count 件物品',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ListingStyle.caption.copyWith(
                color: const Color(0xFF19403D),
                letterSpacing: .16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PackCard extends StatelessWidget {
  const _PackCard({
    required this.pack,
    required this.itemsById,
    required this.onTap,
  });

  final Pack pack;
  final Map<String, Item> itemsById;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final items = pack.items
        .map((id) => itemsById[id])
        .whereType<Item>()
        .toList();
    final itemNames = items
        .map((item) => item.name.trim())
        .where((name) => name.isNotEmpty)
        .take(4)
        .join('，');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 104,
        padding: const EdgeInsets.fromLTRB(22, 12, 20, 12),
        decoration: BoxDecoration(
          color: _packCardColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
        ),
        child: Row(
          children: [
            PackAvatar(items: pack.items.map((id) => itemsById[id])),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pack.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${items.length}件',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.black,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (itemNames.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      itemNames,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
