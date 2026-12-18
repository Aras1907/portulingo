const heartRefillCost = 350, freezeCost = 200, boostCost = 100, repairCost = 150, maxFreezes = 2;
const boostDuration = Duration(minutes: 15);

class Cosmetic {
  final String id, name, emoji, slot; // slot: hat | scarf | glasses
  final int price;
  const Cosmetic(this.id, this.name, this.emoji, this.slot, this.price);
}

const cosmetics = [
  Cosmetic('hat_santo_antonio', 'Santo António hat', '🌿', 'hat', 250),
  Cosmetic('hat_fisherman', 'Fisherman cap', '🎣', 'hat', 200),
  Cosmetic('hat_chef', 'Pastelaria chef hat', '👨‍🍳', 'hat', 300),
  Cosmetic('hat_crown', 'Golden crown', '👑', 'hat', 600),
  Cosmetic('scarf_fc', 'Football scarf', '🧣', 'scarf', 150),
  Cosmetic('scarf_azulejo', 'Azulejo scarf', '🔷', 'scarf', 250),
  Cosmetic('sunglasses', 'Sunglasses', '🕶️', 'glasses', 180),
  Cosmetic('glasses_round', 'Poet glasses', '👓', 'glasses', 120),
];

Cosmetic? cosmeticById(String? id) {
  for (final c in cosmetics) {
    if (c.id == id) return c;
  }
  return null;
}
