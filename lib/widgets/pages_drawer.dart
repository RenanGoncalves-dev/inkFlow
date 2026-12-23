import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/studio_controller.dart';
import '../theme/studio_theme.dart';

class PagesDrawer extends StatelessWidget {
  const PagesDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.read<StudioController>();

    return Selector<StudioController, ({int version, int activeIndex})>(
      selector: (_, c) => (version: c.pagesVersion, activeIndex: c.activePageIndex),
      builder: (_, state, __) {
        final pages = controller.pages;
        return Container(
          width: 210,
          decoration: const BoxDecoration(
            color: StudioTheme.panel,
            border: Border(right: BorderSide(color: StudioTheme.border)),
          ),
          child: Column(
            children: [
              Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: StudioTheme.border)),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'PÁGINAS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: StudioTheme.textSecondary,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Duplicar Página',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      onPressed: controller.duplicatePage,
                      icon: const Icon(Icons.copy_outlined, size: 15),
                    ),
                    IconButton(
                      tooltip: 'Nova Página',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      onPressed: controller.addPage,
                      icon: const Icon(Icons.add, size: 18, color: StudioTheme.accent),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(6),
                  itemCount: pages.length,
                  itemBuilder: (context, index) {
                    final page = pages[index];
                    final isSelected = index == state.activeIndex;
                    return InkWell(
                      onTap: () => controller.switchPage(index),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? StudioTheme.accent.withValues(alpha: 0.14)
                              : StudioTheme.background,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isSelected ? StudioTheme.accent : StudioTheme.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 20,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: StudioTheme.border),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                page.title,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isSelected
                                      ? StudioTheme.textPrimary
                                      : StudioTheme.textSecondary,
                                ),
                              ),
                            ),
                            if (pages.length > 1)
                              InkWell(
                                onTap: () => controller.deletePage(index),
                                child: const Padding(
                                  padding: EdgeInsets.all(2),
                                  child: Icon(Icons.close, size: 14),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: StudioTheme.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    onPressed: controller.addPage,
                    icon: const Icon(Icons.add, size: 16, color: StudioTheme.accent),
                    label: const Text('Nova Página', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
