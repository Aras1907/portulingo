import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/mascot_slot.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  String? preview; // cosmetic id being tried on

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: C.bg,
          scrolledUnderElevation: 0,
          title: Text('Loja', style: ts(22)),
          actions: [Padding(padding: const EdgeInsets.only(right: 20), child: ListenableBuilder(listenable: app, builder: (_, _) => gemChip(app.gems)))],
        ),
        body: ListenableBuilder(
          listenable: app,
          builder: (_, _) {
            void buy(String? err) => err == null ? app.haptic() : toast(context, err);
            final pc = cosmeticById(preview);
            return ListView(padding: const EdgeInsets.all(20), children: [
              Center(child: MascotSlot(size: 170, outfit: {...app.outfit, if (pc != null) pc.slot: pc.id})),
              Center(child: Text(pc == null ? 'Tap an outfit to try it on' : pc.name, style: ts(14, color: C.sub))),
              const SizedBox(height: 14),
              Text('Power-ups', style: ts(18)),
              const SizedBox(height: 10),
              _item('❤️', 'Heart refill', 'Refill all $maxHearts hearts', heartRefillCost, app.hearts >= maxHearts ? 'FULL' : null, () => buy(app.buyHeartRefill())),
              _item('❄️', 'Streak freeze', 'Saves your streak for one missed day. Owned ${app.freezes}/$maxFreezes', freezeCost,
                  app.freezes >= maxFreezes ? 'MAX' : null, () => buy(app.buyFreeze())),
              _item('⚡', 'Double XP', '15 minutes of 2x XP${app.boostActive ? ' (${app.boostLeft.inMinutes + 1} min left, buying adds time)' : ''}', boostCost, null, () => buy(app.buyBoost())),
              const SizedBox(height: 14),
              Text('Mascot outfits', style: ts(18)),
              const SizedBox(height: 10),
              for (final c in cosmetics) _cosmetic(c, buy),
            ]);
          },
        ),
      );

  Widget _item(String e, String title, String sub, int price, String? disabled, VoidCallback onBuy, {Widget? action}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: C.card, border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Text(e, style: const TextStyle(fontSize: 38)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: ts(17)),
                Text(sub, style: ts(13, color: C.sub, w: FontWeight.w700)),
              ]),
            ),
            const SizedBox(width: 8),
            action ?? _buyButton(price, disabled, onBuy),
          ]),
        ),
      );

  Widget _buyButton(int price, String? disabled, VoidCallback onBuy) {
    final off = disabled != null;
    return Chunky(
      color: off ? C.locked : C.blue,
      edge: off ? C.lineD : C.blueD,
      depth: 4,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: off ? null : onBuy,
      child: Text(off ? disabled : '💎 $price', style: ts(14, color: off ? C.sub : Colors.white)),
    );
  }

  Widget _cosmetic(Cosmetic c, void Function(String?) buy) {
    final owned = app.owns(c.id), on = app.equipped[c.slot] == c.id;
    final sub = '${c.slot[0].toUpperCase()}${c.slot.substring(1)}${on ? ' - equipped' : ''}';
    return GestureDetector(onTap: () => setState(() => preview = c.id), child: _item(c.emoji, c.name, sub, c.price, null, () => buy(app.buyCosmetic(c.id)),
        action: !owned ? null : Chunky(
          color: on ? C.green : C.card,
          edge: on ? C.greenD : C.line,
          border: on ? null : C.line,
          depth: 4,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          onTap: () => app.toggleEquip(c.id),
          child: Text(on ? 'WORN' : 'WEAR', style: ts(14, color: on ? Colors.white : C.text)),
        )));
  }
}
