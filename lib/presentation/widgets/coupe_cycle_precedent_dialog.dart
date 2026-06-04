import 'package:dendro3/domain/model/arbre.dart';
import 'package:dendro3/domain/model/arbreMesure.dart';
import 'package:dendro3/presentation/viewmodel/baseList/arbre_list_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const Color _colorBlue1 = Color(0xFF598979);
const Color _colorMarron = Color(0xFF8B5500);

const List<MapEntry<String, String>> _coupeItems = [
  MapEntry('', 'Sélectionnez une option'),
  MapEntry('C', 'chablis'),
  MapEntry('E', 'exploité'),
  MapEntry('NR', 'Arbre non retrouvé'),
];

/// Ouvre le mini-formulaire d'édition de la coupe sur la mesure du cycle
/// précédent. [onSaved] reçoit l'arbre rafraîchi (avec la mesure mise à jour)
/// ainsi que la nouvelle valeur de coupe, pour que le formulaire appelant
/// puisse synchroniser sa référence et basculer bouton ⇄ information.
Future<void> showCoupeCyclePrecedentDialog({
  required BuildContext context,
  required Arbre arbre,
  required ArbreMesure previousMesure,
  int? previousNumCycle,
  required void Function(Arbre updatedArbre, String? newCoupe) onSaved,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _CoupeCyclePrecedentDialog(
      arbre: arbre,
      previousMesure: previousMesure,
      previousNumCycle: previousNumCycle,
      onSaved: onSaved,
    ),
  );
}

class _CoupeCyclePrecedentDialog extends ConsumerStatefulWidget {
  final Arbre arbre;
  final ArbreMesure previousMesure;
  final int? previousNumCycle;
  final void Function(Arbre updatedArbre, String? newCoupe) onSaved;

  const _CoupeCyclePrecedentDialog({
    required this.arbre,
    required this.previousMesure,
    required this.previousNumCycle,
    required this.onSaved,
  });

  @override
  ConsumerState<_CoupeCyclePrecedentDialog> createState() =>
      _CoupeCyclePrecedentDialogState();
}

class _CoupeCyclePrecedentDialogState
    extends ConsumerState<_CoupeCyclePrecedentDialog> {
  late String _coupe;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Normalise la casse et ignore les valeurs inconnues (ex. ancien 'f', 't')
    // pour éviter un crash du Dropdown (la valeur doit exister dans les items).
    final raw = widget.previousMesure.coupe?.toUpperCase();
    _coupe = (raw != null && _coupeItems.any((e) => e.key == raw)) ? raw : '';
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final String? newCoupe = _coupe == '' ? null : _coupe;
      final updatedArbre = await ref
          .read(arbreListViewModelStateNotifierProvider.notifier)
          .updateMesureCoupe(
            widget.arbre,
            widget.previousMesure,
            newCoupe,
          );
      widget.onSaved(updatedArbre, newCoupe);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = "Échec de l'enregistrement : $e";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Arbre absent"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Arbre n° ${widget.arbre.idArbreOrig} — ${widget.arbre.codeEssence}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "L'arbre a été coupé / est tombé / n'est pas retrouvé, entre le "
              "cycle précédent et le cycle actuel. Saisissez l'information "
              "adaptée ici, et elle sera reportée au cycle précédent. Les "
              "autres mesures du cycle précédent ne sont pas modifiées.",
              style: TextStyle(fontSize: 12, color: _colorMarron),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _coupe,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Coupe',
                border: OutlineInputBorder(
                  borderSide: BorderSide(color: _colorBlue1),
                ),
              ),
              items: _coupeItems
                  .map((e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value),
                      ))
                  .toList(),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _coupe = value ?? ''),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(color: _colorMarron, fontSize: 12)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: _colorBlue1),
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Enregistrer'),
        ),
      ],
    );
  }
}
