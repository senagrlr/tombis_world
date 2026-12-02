import 'package:material_ui/material_ui.dart';

import '../../../core/constants/asset_paths.dart';
import '../../../l10n/app_localizations.dart';

class RatePopupDialog extends StatelessWidget {
  final VoidCallback onYes;

  const RatePopupDialog({
    super.key,
    required this.onYes,
  });

  static const Color _brown = Color(0xFF9D6D4D);
  static const Color _darkBrown = Color(0xFF704A35);
  static const Color _cream = Color(0xFFF9EFDF);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final screen = MediaQuery.sizeOf(context);

    final popupWidth =
    (screen.width - 36).clamp(260.0, 380.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 20,
      ),
      child: SizedBox(
        width: popupWidth,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 350,
            height: 440,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Positioned(
                  top: 135,
                  left: 0,
                  right: 0,
                  bottom: 28,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _cream,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: _brown,
                        width: 6,
                      ),
                    ),
                  ),
                ),

                Positioned(
                  top: 155,
                  left: 18,
                  right: 18,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.ratePopupTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: _darkBrown,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        l10n.ratePopupDescription,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.3,
                          fontWeight: FontWeight.w800,
                          color: _brown,
                        ),
                      ),

                      const SizedBox(height: 18),

                      Image.asset(
                        AssetPaths.rateStar,
                        width: 245,
                        height: 48,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
                ),

                Positioned(
                  top: 0,
                  child: Image.asset(
                    AssetPaths.rateTombi,
                    width: 230,
                    height: 175,
                    fit: BoxFit.contain,
                  ),
                ),

                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment:
                    MainAxisAlignment.center,
                    children: [
                      _imageButton(
                        asset: AssetPaths.rateNo,
                        onTap: () {
                          Navigator.of(context).pop();
                        },
                      ),

                      const SizedBox(width: 65),

                      _imageButton(
                        asset: AssetPaths.rateYes,
                        onTap: onYes,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imageButton({
    required String asset,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Image.asset(
        asset,
        width: 76,
        height: 76,
        fit: BoxFit.contain,
      ),
    );
  }
}
