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
        final pageCount = pages.length.toString().padLeft(2, '0');

        return Container(
          width: 220,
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
                    const Text(
                      'PÁGINAS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: StudioTheme.textSecondary,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        border: Border.all(color: StudioTheme.borderStrong),
                      ),
                      child: Text(
                        pageCount,
                        style: const TextStyle(
                          fontSize: 10,
                          color: StudioTheme.textSecondary,
                          fontFeatures: StudioTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const Spacer(),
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
                      icon: const Icon(Icons.add, size: 17, color: StudioTheme.accent),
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
                    final folio = (index + 1).toString().padLeft(2, '0');
                    return InkWell(
                      onTap: () => controller.switchPage(index),
                      borderRadius: BorderRadius.zero,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? StudioTheme.surfaceElevated
                              : StudioTheme.background,
                          border: Border(
                            left: BorderSide(
                              color: isSelected
                                  ? StudioTheme.accent
                                  : StudioTheme.border,
                              width: isSelected ? 2 : 1,
                            ),
                            top: BorderSide(
                              color: isSelected
                                  ? StudioTheme.borderStrong
                                  : StudioTheme.border,
                            ),
                            right: BorderSide(
                              color: isSelected
                                  ? StudioTheme.borderStrong
                                  : StudioTheme.border,
                            ),
                            bottom: BorderSide(
                              color: isSelected
                                  ? StudioTheme.borderStrong
                                  : StudioTheme.border,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 22,
                              height: 32,
                              decoration: BoxDecoration(
                                color: StudioTheme.textPrimary,
                                border: Border.all(color: StudioTheme.borderStrong),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                folio,
                                style: const TextStyle(
                                  color: StudioTheme.background,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: StudioTheme.tabularFigures,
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
                              Tooltip(
                                message: 'Remover Página',
                                child: InkWell(
                                  onTap: () => controller.deletePage(index),
                                  borderRadius: BorderRadius.zero,
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.close,
                                      size: 14,
                                      color: StudioTheme.danger,
                                    ),
                                  ),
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
                    onPressed: controller.addPage,
                    icon: const Icon(Icons.add, size: 16, color: StudioTheme.accent),
                    label: const Text('Nova Página'),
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
