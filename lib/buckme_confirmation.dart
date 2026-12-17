import 'package:material_ui/material_ui.dart';

import 'buckme_format.dart';
import 'buckme_sound.dart';
import 'buckme_style.dart';

Future<bool> confirmBuckMeTransfer(
  BuildContext context, {
  required String title,
  required String recipient,
  required num amount,
  required String message,
}) async {
  FocusScope.of(context).unfocus();
  BuckMeSound.tap.play();
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: bmSurface,
    builder: (sheetContext) {
      void close(bool confirmed) {
        if (ModalRoute.of(sheetContext)?.isCurrent != true) return;
        BuckMeSound.tap.play();
        Navigator.of(sheetContext).pop(confirmed);
      }

      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: bmSurfaceSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatMoney(amount, cents: true),
                        style: const TextStyle(
                          color: bmPurple,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Para: $recipient'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(message, style: const TextStyle(color: bmMuted)),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => close(true),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Confirmar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: bmPurple,
                  side: const BorderSide(color: bmPurple, width: 1.5),
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => close(false),
                icon: const Icon(Icons.close_rounded),
                label: const Text('Cancelar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: bmInk,
                  side: const BorderSide(color: bmBorder),
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  return confirmed == true;
}
