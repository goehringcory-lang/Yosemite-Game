# Economy: trade, barter and gear sales

There is no money. You trade goods: food, forage, fish, store goods, cans of King Cobra and spare climbing gear. Everything has a **trade value** in one unit (1 food energy), shops want different things, and a shop that has taken a lot of one kind of thing pays less for more of it.

## What it does

- **Values.** `TradeValues.base(id)` gives an item's base value: food is its energy times a keeping factor (1.0 / 1.1 / 1.2 by shelf life), non-edibles are 70 % of their cooking-pot energy, the acorn chain is hand-set, and `SET_VALUES` fixes King Cobra (20) and curios. Gear values come from `GearData.trade_value`.
- **Tastes.** Each shop has a `ShopData.tastes` profile (`store`, `outfitter` for Marty, `angler` for Greg, `climber`). `TradeValues.worth_to(shop, id, ...)` combines taste, season (x0.85 peak, x1.0 lean, x1.3 off), last-day-of-shelf-life (x0.5) and the shop's current glut. Store buyback is at most 50 % of the shelf price.
- **Gluts.** `Market` (autoload, persisted) tracks per-shop, per-sort glut: about 5 % lower per unit sold, floor 40 %, recovering about 6 points a day. King Cobra drops 25 % a can and recovers 1 a day. A shop can run a tab of up to 25.
- **Paying.** `Barter.pay(price, shop)` pays any goods (`plan()` previews it and the vendor card shows it); it never takes what a route or quest still needs (`Barter.reserved`). `Barter.pay_food(energy)` is for people eating (Muir, Wren, rescues, Chongo). A quest `pay` step with a `shop` key is a goods trade with that shop (Marty's guidebook costs 20, the kit 45, the puffy 58).
- **Selling gear.** `GearSale`: climbers (and shops with `buys_gear`) buy true spares at `buy_rate` of `trade_value`. You always keep as much of a piece as the hungriest route asks for (`keep_floor`). Climbers pay in food that keeps and never in cans. They swap up to three draws for a can of King Cobra, a cam for two, ascenders two, haul bag three, portaledge five. A can is shared at the fire after a new route, with a toast.
- **Early game.** Three spring strawberries buy the guidebook; six miner's lettuce buy pilot bread.

## Key files

| File | Role |
|------|------|
| `scripts/shop/trade_values.gd` (`TradeValues`) | Base values, tastes, season, `worth_to`, shelf prices, `gear_value`. |
| `scripts/shop/market.gd` (autoload `Market`) | Gluts and tabs; resets daily; saved. |
| `scripts/shop/barter.gd` (`Barter`) | `purse`, `can_afford`, `plan`, `pay`, `pay_food`, `reserved`, `goods`. |
| `scripts/shop/vendor.gd` (`Vendor`), `shop_offer.gd`, `shop_data.gd` | The trader, one offer, one shop (`data/shops/*.tres`: curry_store, village_store, curry_mountain_shop, el_portal_freight, camp4_rack, camp4_bigwall, greg_flies). |
| `scripts/shop/gear_sale.gd` (`GearSale`) | Selling gear, the climbers' wanted piece, can swaps, fire toasts. |
| `scripts/story/gear_data.gd`, `data/gear/*.tres` | `trade_value` per piece. |
| `scripts/story/food_db.gd`, `larder.gd`, `granary.gd`, `cooking.gd`, `recipes.gd` | Food energy, keeping, spoiling, cooking (inputs to values). |

## How to extend it safely

**Add a shop:** a `ShopData` in `data/shops/`, a `tastes` profile, a `Vendor` or NPC with `shop`, and add its path to `TradeValues.SHOPS` so the invariant test sees it.

**Add an item people can trade:** give it value through its food energy or a `SET_VALUES` entry; check that no shop sells it for less than any buyer would pay (see the invariant below). Curios go in `TradeValues.CURIOS`.

**Add gear:** set `GearData.trade_value`; decide whether it is swappable or sold by climbers; keep `keep_floor` meaningful.

**Tune carefully.** The design pushed multipliers into 0.5 to 1.5 and kept King Cobra at about 1.25x the store price so it cannot become a money loop. Keep that shape.

## The invariant

`tests/trade_test`: **no shop item is worth its price to any buyer in any season** (King Cobra at Camp 4 is the one stated exception). If you add a shelf item or a taste, run it first.

## Known gotchas

- Loves in gift tastes must be giftable food, not story items (`Friendship`).
- Board notes may ask for fish; `cooking_test` checks fish seasons.
- `Vendor.trade_for(offer, data)` takes the shop data (a merge once broke on its signature).
- Food-only quest rewards are capped by `homestead_test`; see [HOMESTEAD.md](HOMESTEAD.md).
- A quest `pay` step either takes food by energy (`pay_food`) or goods by shop (`shop` key): do not mix them up.

## Tests that guard it

`trade_test`, `climber_trades_test`, `gear_tent_test`, `gear_bag_test`, `cooking_test`, `chef_test`, `story_test`, `qol_test`, `perks_test` (Gallery Eye raises store trade value).

## Related

[QUESTS.md](QUESTS.md), [HOMESTEAD.md](HOMESTEAD.md), [CLIMBING.md](CLIMBING.md), [LESSONS.md](LESSONS.md) (the trading lesson).
