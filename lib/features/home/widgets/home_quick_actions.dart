import 'package:material_ui/material_ui.dart';

import '../../education/education_theme.dart';
import '../home_models.dart';
import 'home_shared_widgets.dart';

class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({super.key, required this.onSelectTab});

  final ValueChanged<int> onSelectTab;

  Widget _buildCard(HomeQuickActionSpec action) {
    void onTap() => onSelectTab(action.targetTabIndex);
    return Expanded(
      child: Semantics(
        container: true,
        button: true,
        label: '${action.label}, ${action.semanticHint}',
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Card(
                color: EduColors.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(EduRadii.inner),
                  side: const BorderSide(color: EduColors.line),
                ),
                child: InkWell(
                  onTap: onTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 74,
                      minWidth: double.infinity,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 42, 8, 12),
                      child: ExcludeSemantics(
                        child: Text(
                          action.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: EduColors.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              child: ExcludeSemantics(
                child: GestureDetector(
                  onTap: onTap,
                  behavior: HitTestBehavior.opaque,
                  child: Home3dIcon(
                    assetPath: action.iconAsset,
                    fallbackIcon: action.fallbackIcon,
                    size: 54,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoByTwo =
            constraints.maxWidth < 340 ||
            MediaQuery.textScalerOf(context).scale(12) > 13.5;

        if (twoByTwo) {
          return Column(
            children: [
              Row(
                children: [
                  _buildCard(kHomeQuickActions[0]),
                  const SizedBox(width: 10),
                  _buildCard(kHomeQuickActions[1]),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildCard(kHomeQuickActions[2]),
                  const SizedBox(width: 10),
                  _buildCard(kHomeQuickActions[3]),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            for (int i = 0; i < kHomeQuickActions.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              _buildCard(kHomeQuickActions[i]),
            ],
          ],
        );
      },
    );
  }
}
