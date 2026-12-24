# The only place the game talks to Google Play Billing. Vehicles are one-time, non-consumable products.
extends Node

signal bought(product_id: String, token: String, acknowledged: bool)
signal prices_changed

const Vehicles := preload("res://scripts/vehicles.gd")
const Rules := preload("res://scripts/rules.gd")

var prices := {}
var _client := BillingClient.new()

func _ready() -> void:
	add_child(_client)
	_client.connected.connect(_on_connected)
	_client.query_product_details_response.connect(_on_details)
	_client.query_purchases_response.connect(_on_purchases)
	_client.on_purchase_updated.connect(_on_purchases)
	_client.start_connection()

func _on_connected() -> void:
	var ids := PackedStringArray(Rules.PACKS.keys() + [Rules.REMOVE_ADS])
	for stats: Dictionary in Vehicles.ALL.values():
		if stats["product"]:
			ids.append(stats["product"])
	_client.query_product_details(ids, BillingClient.ProductType.INAPP)
	restore()

# Gives back vehicles and "remove ads" after a reinstall, and finishes interrupted purchases.
func restore() -> void:
	_client.query_purchases(BillingClient.ProductType.INAPP)

func _on_details(response: Dictionary) -> void:
	for details: Dictionary in response.get("product_details", []):
		var offers: Array = details.get("one_time_purchase_offer_details_list", [])
		if not offers.is_empty():
			prices[details["product_id"]] = offers[0]["formatted_price"]
	prices_changed.emit()

# shortcut: purchases are trusted on the device with no server check; verify on a server if cheating costs money.
func _on_purchases(response: Dictionary) -> void:
	if response.get("response_code") == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED:
		restore()
	if response.get("response_code") != BillingClient.BillingResponseCode.OK:
		return
	for purchase: Dictionary in response.get("purchases", []):
		# a pending payment (cash, slow bank) grants nothing yet
		if purchase.get("purchase_state") != BillingClient.PurchaseState.PURCHASED:
			continue
		for id: String in purchase.get("product_ids", []):
			bought.emit(id, purchase["purchase_token"], purchase.get("is_acknowledged", false))

# Call only after the goods are saved. Coin packs are consumed so they can be bought again;
# Play refunds anything neither consumed nor acknowledged within three days.
func finish(product_id: String, token: String, acknowledged: bool) -> void:
	if Rules.PACKS.has(product_id):
		_client.consume_purchase(token)
	elif not acknowledged:
		_client.acknowledge_purchase(token)

# Play may be unreachable at launch; opening the shop tries again.
func reconnect() -> void:
	if not _client.is_ready():
		_client.start_connection()

func buy(product_id: String) -> void:
	if prices.has(product_id):
		_client.purchase(product_id)
