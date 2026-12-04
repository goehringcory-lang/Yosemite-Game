class_name ShopOffer
extends Resource
## One thing a vendor trades: a piece of gear or an item, paid for in food.
##
## Prices are in food energy, the currency of hungry climbers: the vendor
## takes food from your pack, the soonest to spoil first, until the price
## is covered.

@export_enum("gear", "item") var kind := "gear"
## A GearData id (kind "gear") or ItemData id (kind "item").
@export var id := ""
@export var amount := 1
## Food energy the vendor wants for it.
@export var price := 30
## A straight swap instead: items the vendor wants for it, as item id ->
## count (Greg takes fish for his best flies). When set, [member price] is
## ignored.
@export var trade: Dictionary = {}
## Gear you must already own for this offer to show up, as gear id -> count.
## Trades round out a rack; the piece that opens a new tier comes from quests.
@export var requires: Dictionary = {}
## Largest number you can own through trades (0 = no limit).
@export var max_owned := 0
## Only once a day (the King Cobra swaps: "one's plenty before a climb").
@export var once_a_day := false
## Quest id that must be completed before this offer appears ("" = always).
@export var requires_quest := ""
## Seasons this is on the shelf (none ticked = all year): the winter hats in
## fall and winter, the sun hats in spring and summer.
@export_flags("Spring", "Summer", "Fall", "Winter") var seasons := 0


## Is it on the shelf in [param season] (GameClock.Season)?
func in_season(season: int) -> bool:
	return seasons == 0 or seasons & (1 << season) != 0
