# Treasure artwork

Place transparent original PNGs here as `gold_coin.png`, `ruby.png`,
`emerald.png`, `sapphire.png`, `amethyst.png`, `pearl.png`, and
`diamond.png`. A 16×16 canvas is a starting point for single items.
Use optional `<item>_pickup.png` files for alternate world silhouettes
or piles. Assign the textures in `data/economy/treasures.tres`.
See [Economy, Treasure and Fortune](../../../tests/ECONOMY_TREASURE_FORTUNE.md).

The active gold art is `assets/gold.png`. The supplied sheet has eight
32×32 frames in one row. `gold_spin.tres` loops them at 10 FPS for world
pickups, and `gold_icon.tres` uses the first frame for the balance.
Reduced Effects uses the still coin for pickups.
